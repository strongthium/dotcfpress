/**
 * GrandRanker feed importer: reads a GrandRanker RSS feed and makes each article a post (its text, featured image,
 * pictures and structured data), on its own every hour, twice a day or once a day, or at once from its page in Plugins.
 *
 *   action  template_redirect  when it is time, imports in the background (the visitor isn't kept waiting)
 *   action  head               prints the article's schema.org JSON-LD on its post
 *
 * An article is known by its guid (kept in the post's meta, "grandranker"); one already brought in is skipped, or
 * updated when "update" is on and the feed changed it. A post in the trash is never brought back; one removed for
 * good (purge) is brought in again by the next import.
 *
 * The pictures of an article (its featured image and the ones in its text) are copied into the media library, and the
 * text points at the copies. "Last Updated: <date>" at the top of the text is taken out and becomes the post's date.
 */
component extends="core.PluginBase" {

    variables.hours = { hourly: 1, twicedaily: 12, daily: 24 };
    variables.months = "jan,feb,mar,apr,may,jun,jul,aug,sep,oct,nov,dec";

    public void function register(required any hooks) {
        arguments.hooks.addAction("template_redirect", this, "maybeRun");
        arguments.hooks.addAction("head", this, "printSchema");
    }

    /** When the last import is older than the chosen frequency, imports in a background thread. */
    public void function maybeRun(struct route = {}) {
        if (!len(trim(setting("feedUrl") ?: ""))) return;
        if (!isDue()) return;
        var o = variables.app.options;
        o.set("grandranker.lock", variables.app.util.dbDate());
        try {
            thread name="grandranker-#lCase(left(replace(createUUID(), '-', '', 'all'), 12))#" action="run" {
                try { run("schedule"); } catch (any e) { cflog(file = "dotcfpress", type = "error", text = "GrandRanker: #e.message#"); }
            }
        } catch (any e) {
            // No background threads here: import now.
            run("schedule");
        }
    }

    private boolean function isDue() {
        var o = variables.app.options;
        var util = variables.app.util;
        var lock = util.parseDbDate(o.get("grandranker.lock", ""));
        if (isDate(lock) && dateDiff("n", lock, now()) < 10) return false;
        var last = util.parseDbDate(o.get("grandranker.lastRun", ""));
        var every = variables.hours[setting("frequency") ?: "hourly"] ?: 1;
        return !isDate(last) || dateDiff("n", last, now()) >= every * 60;
    }

    /** Reads the feed and imports its articles; returns { rows: [{title, status, message, postId}], error }. */
    public struct function run(string trigger = "manual") {
        var o = variables.app.options;
        var result = { rows: [], error: "", trigger: arguments.trigger, at: variables.app.util.dbDate() };
        o.set("grandranker.lock", result.at);
        try {
            var feed = loadFeed();
            for (var item in feed.items) {
                try { arrayAppend(result.rows, importItem(item)); }
                catch (any e) { arrayAppend(result.rows, { title: item.title, status: "failed", message: e.message, postId: 0 }); }
            }
        } catch (any e) {
            result.error = e.message;
        }
        o.set("grandranker.lastRun", variables.app.util.dbDate());
        o.set("grandranker.lock", "");
        o.set("grandranker.log", result);
        return result;
    }

    // ---------------------------------------------------------------- the feed

    /** {title, items: [{guid, title, link, description, content, categories, image, date}]} */
    public struct function loadFeed() {
        var u = trim(setting("feedUrl") ?: "");
        if (!reFindNoCase("^https?://", u)) throw(type = "DotCFPress.Invalid", message = "No feed address: paste your GrandRanker feed URL in the settings.");
        cfhttp(url = u, method = "get", timeout = 30, redirect = true, result = "local.res", useragent = "Mozilla/5.0 (compatible; DotCFPress GrandRanker importer)") {
            cfhttpparam(type = "header", name = "Accept", value = "application/rss+xml, application/xml;q=0.9, text/xml;q=0.8, */*;q=0.5");
        }
        var code = val(listFirst(local.res.statusCode ?: "0", " "));
        if (code != 200) throw(type = "DotCFPress.Invalid", message = "The feed answered #local.res.statusCode ?: 'nothing'#.");
        var body = trim(toString(local.res.fileContent));
        if (!len(body)) throw(type = "DotCFPress.Invalid", message = "The feed was empty.");
        var doc = "";
        try { doc = xmlParse(body); } catch (any e) { throw(type = "DotCFPress.Invalid", message = "The feed is not valid RSS (#e.message#)."); }
        var feed = { title: "", items: [] };
        var channel = xmlSearch(doc, "//*[local-name()='channel']");
        if (arrayLen(channel)) feed.title = childText(channel[1], "title");
        for (var node in xmlSearch(doc, "//*[local-name()='item']")) {
            var item = { title: childText(node, "title"), link: childText(node, "link"), description: childText(node, "description"),
                         content: childText(node, "encoded"), guid: childText(node, "guid"), categories: [], image: "", date: "" };
            if (!len(item.content)) item.content = item.description;
            if (!len(item.guid)) item.guid = len(item.link) ? item.link : hash(item.title);
            if (!len(item.title) && !len(item.content)) continue;
            for (var c in node.xmlChildren) {
                var name = lCase(listLast(c.xmlName, ":"));
                if (name == "category" && len(trim(c.xmlText))) arrayAppend(item.categories, trim(c.xmlText));
                if (name == "enclosure" && !len(item.image)) {
                    var eu = c.xmlAttributes.url ?: "";
                    if (left(c.xmlAttributes.type ?: "", 6) == "image/" || reFindNoCase("\.(jpe?g|png|gif|webp)(\?.*)?$", eu)) item.image = eu;
                }
            }
            var pub = childText(node, "pubDate");
            if (len(pub)) { try { item.date = parseDateTime(pub); } catch (any ignored) {} }
            arrayAppend(feed.items, item);
        }
        return feed;
    }

    /** The text of a child element. Its CDATA is part of xmlText already; it is only added when it isn't. */
    private string function childText(required any node, required string name) {
        for (var c in arguments.node.xmlChildren) {
            if (lCase(listLast(c.xmlName, ":")) != lCase(arguments.name)) continue;
            var text = c.xmlText;
            var cdata = c.xmlCData ?: "";
            if (len(cdata) && !find(cdata, text)) text &= cdata;
            return trim(text);
        }
        return "";
    }

    // ---------------------------------------------------------------- one article

    private struct function importItem(required struct item) {
        var app = variables.app;
        var util = app.util;
        var title = trim(util.stripHtml(arguments.item.title));
        var row = { title: title, status: "skipped", message: "Already imported", postId: 0 };
        var fingerprint = hash(arguments.item.title & "|" & arguments.item.content & "|" & arguments.item.image);
        var existing = findExisting(arguments.item.guid, title);
        if (!isNull(local.existing)) {
            row.postId = existing.id;
            if (existing.status == "trash") { row.message = "In the trash: not brought back (remove it for good below to import it again)"; return row; }
            var known = app.content.meta(existing).grandranker ?: {};
            if (setting("updateExisting") != true || (known.hash ?: "") == fingerprint) return row;
        }

        // The JSON-LD goes in the page's head; scripts and styles go.
        var html = arguments.item.content;
        var schema = [];
        for (var block in reMatchNoCase("<script[^>]*application/ld\+json[^>]*>[\s\S]*?</script>", html)) {
            var json = trim(reReplaceNoCase(block, "^<script[^>]*>|</script>$", "", "all"));
            if (isJSON(json)) arrayAppend(schema, serializeJSON(deserializeJSON(json)));
        }
        html = trim(reReplaceNoCase(html, "<(script|style|iframe|object|embed)\b[\s\S]*?</\1\s*>", "", "all"));
        html = reReplaceNoCase(html, "\son[a-z]+\s*=\s*(""[^""]*""|'[^']*')", "", "all");
        // "Last Updated: November 6, 2026" opens the text: it becomes the post's date instead.
        var stamp = lastUpdated(html);
        html = stamp.html;
        if (!len(html)) { row.status = "failed"; row.message = "The article has no text"; return row; }

        var meta = isNull(local.existing) ? {} : app.content.meta(existing);
        var before = meta.grandranker ?: {};
        var author = isNull(local.existing) ? val(app.db.scalar("SELECT id FROM {users} WHERE role = 'admin' ORDER BY id", {}, 0)) : val(existing.author_id);

        // The pictures in the text are copied into the media library (the ones copied before are used again).
        var pics = localizeImages(html, isStruct(before.media ?: "") ? before.media : {}, author, title);
        html = pics.html;

        meta.grandranker = { guid: arguments.item.guid, hash: fingerprint, source: arguments.item.link, schema: schema, media: pics.media };
        if (len(before.image ?: "")) meta.grandranker.image = before.image;
        var input = { id: isNull(local.existing) ? 0 : existing.id, type: "post", title: title, content: html, excerpt: util.stripHtml(arguments.item.description), meta: meta };
        if (isNull(local.existing)) {
            input.status = setting("postStatus") == "draft" ? "draft" : "published";
            var slug = listLast(reReplace(reReplace(arguments.item.link, "^https?://[^/]+", ""), "/+$", ""), "/");
            if (len(slug)) input.slug = slug;
            // The article's own date ("Last Updated"), else the feed's; a date still to come would schedule the post.
            var when = isDate(stamp.date) ? stamp.date : arguments.item.date;
            if (isDate(stamp.date) && isDate(arguments.item.date)) when = createDateTime(year(stamp.date), month(stamp.date), day(stamp.date), hour(arguments.item.date), minute(arguments.item.date), second(arguments.item.date));
            if (isDate(when) && when <= now()) input.published_at = util.dbDate(when);
            var cat = len(trim(setting("category") ?: "")) ? app.content.getTerm("category", trim(setting("category"))) : javacast("null", "");
            if (!isNull(local.cat)) input.categories = [cat.id];
            input.author_id = author;
        }
        var id = app.content.save(input, author);
        row.postId = id;
        row.status = isNull(local.existing) ? "imported" : "updated";
        row.message = isNull(local.existing) ? (input.status == "published" ? "Published" : "Saved as a draft") : "Updated from the feed";
        if (arrayLen(pics.failed)) row.message &= " (#arrayLen(pics.failed)# picture(s) couldn't be copied and still load from GrandRanker)";

        if (setting("featuredImage") == true && len(arguments.item.image)) {
            try { featuredImage(id, arguments.item.image, title); }
            catch (any e) { row.message &= " (the featured image failed: #e.message#)"; }
        }
        return row;
    }

    /**
     * Takes the "Last Updated: <date>" (or "Last Modified") line out of the text, wherever it stands (at the top, or
     * after the table of contents): {html, date}. date is "" when there is none or it can't be read; a line that is
     * there is taken out either way.
     */
    private struct function lastUpdated(required string html) {
        var out = { html: arguments.html, date: "" };
        var pattern = "<p\b[^>]*>\s*(?:<(?:em|i|strong|b|span)\b[^>]*>\s*)*Last\s+(?:Updated|Modified)\s*:?\s*([^<]{4,40}?)\s*(?:</(?:em|i|strong|b|span)>\s*)*</p>\s*";
        var m = reFindNoCase(pattern, arguments.html, 1, true);
        if (m.pos[1] == 0) return out;
        out.date = readDate(mid(arguments.html, m.pos[2], m.len[2]));
        out.html = trim(reReplaceNoCase(arguments.html, pattern, "", "all"));
        return out;
    }

    /** "November 6, 2026", "Nov 6 2026", "6 November 2026" or "2026-11-06" as a date ("" when it isn't one). */
    private any function readDate(required string text) {
        var s = trim(arguments.text);
        var y = 0; var mo = 0; var d = 0;
        var iso = reFind("(\d{4})-(\d{1,2})-(\d{1,2})", s, 1, true);
        if (iso.pos[1]) {
            y = val(mid(s, iso.pos[2], iso.len[2])); mo = val(mid(s, iso.pos[3], iso.len[3])); d = val(mid(s, iso.pos[4], iso.len[4]));
        } else {
            var md = reFindNoCase("([a-z]{3})[a-z]*\.?\s+(\d{1,2})(?:st|nd|rd|th)?,?\s+(\d{4})", s, 1, true);
            var dm = reFindNoCase("(\d{1,2})(?:st|nd|rd|th)?\s+([a-z]{3})[a-z]*\.?,?\s+(\d{4})", s, 1, true);
            if (md.pos[1]) {
                mo = listFindNoCase(variables.months, mid(s, md.pos[2], md.len[2])); d = val(mid(s, md.pos[3], md.len[3])); y = val(mid(s, md.pos[4], md.len[4]));
            } else if (dm.pos[1]) {
                d = val(mid(s, dm.pos[2], dm.len[2])); mo = listFindNoCase(variables.months, mid(s, dm.pos[3], dm.len[3])); y = val(mid(s, dm.pos[4], dm.len[4]));
            }
        }
        if (y < 1990 || mo < 1 || mo > 12 || d < 1 || d > daysInMonth(createDate(y, mo, 1))) return "";
        return createDateTime(y, mo, d, 12, 0, 0);
    }

    /**
     * Copies the pictures of the text that live on another site into the media library and points the text at them.
     * known: {picture address: media id} copied before. Returns {html, media (the same, for the post's meta), failed}.
     */
    private struct function localizeImages(required string html, required struct known, required numeric userId, required string title) {
        var app = variables.app;
        var out = { html: arguments.html, media: {}, failed: [] };
        var host = lCase(reReplace(app.siteUrl(), "^https?://(www\.)?([^/:]+).*$", "\2"));
        for (var tag in reMatchNoCase("<img\b[^>]*>", arguments.html)) {
            var src = attrOf(tag, "src");
            if (!reFindNoCase("^https?://", src)) continue;
            if (lCase(reReplace(src, "^https?://(www\.)?([^/:]+).*$", "\2")) == host) continue;
            var alt = attrOf(tag, "alt");
            var m = javacast("null", "");
            var mediaId = val(arguments.known[src] ?: (out.media[src] ?: 0));
            if (mediaId > 0) m = app.media.get(mediaId);
            if (isNull(local.m)) {
                try {
                    mediaId = download(src, arguments.userId, len(alt) ? alt : arguments.title, alt);
                    m = app.media.get(mediaId);
                } catch (any e) {
                    arrayAppend(out.failed, src);
                    continue;
                }
            }
            out.media[src] = m.id;
            var copy = setAttr(tag, "src", app.media.fileUrl(m));
            copy = setAttr(copy, "data-media-id", m.id);
            if (val(m.width) && !len(attrOf(copy, "width"))) copy = setAttr(copy, "width", m.width);
            if (val(m.height) && !len(attrOf(copy, "height"))) copy = setAttr(copy, "height", m.height);
            out.html = replace(out.html, tag, copy, "all");
        }
        return out;
    }

    private string function attrOf(required string tag, required string name) {
        var m = reFindNoCase("\s#arguments.name#\s*=\s*(""([^""]*)""|'([^']*)')", arguments.tag, 1, true);
        if (!m.pos[1]) return "";
        return m.pos[3] ? mid(arguments.tag, m.pos[3], m.len[3]) : (m.pos[4] ? mid(arguments.tag, m.pos[4], m.len[4]) : "");
    }

    private string function setAttr(required string tag, required string name, required string value) {
        var v = ' #arguments.name#="#variables.app.util.attr(arguments.value)#"';
        if (reFindNoCase("\s#arguments.name#\s*=", arguments.tag))
            return reReplaceNoCase(arguments.tag, "\s#arguments.name#\s*=\s*(""[^""]*""|'[^']*')", v, "one");
        return reReplace(arguments.tag, "\s*/?>$", v & (right(arguments.tag, 2) == "/>" ? " />" : ">"), "one");
    }

    /** Downloads a picture into the media library: its id. */
    private numeric function download(required string imageUrl, required numeric userId, required string title, string alt = "") {
        var name = listFirst(listLast(reReplace(arguments.imageUrl, "[?##].*$", ""), "/"), "?");
        if (!reFindNoCase("\.(jpe?g|png|gif|webp)$", name)) name &= ".jpg";
        var temp = getTempDirectory() & "gr-" & lCase(left(replace(createUUID(), "-", "", "all"), 12)) & "-" & name;
        cfhttp(url = arguments.imageUrl, method = "get", timeout = 60, getAsBinary = "yes", redirect = true, result = "local.img", useragent = "Mozilla/5.0 (compatible; DotCFPress GrandRanker importer)");
        if (val(listFirst(local.img.statusCode ?: "0", " ")) != 200) throw(type = "DotCFPress.Invalid", message = "the image answered #local.img.statusCode ?: 'nothing'#");
        fileWrite(temp, local.img.fileContent);
        try {
            return variables.app.media.importFile(temp, name, arguments.userId, { title: arguments.title, alt: len(arguments.alt) ? arguments.alt : arguments.title });
        } finally {
            if (fileExists(temp)) fileDelete(temp);
        }
    }

    /** The post brought in from this guid (or, for posts from before guids were kept, with this title). */
    private any function findExisting(required string guid, required string title) {
        var db = variables.app.db;
        for (var r in db.rows("SELECT id, meta FROM {posts} WHERE type = 'post' AND meta LIKE :q", { q: "%" & replace(arguments.guid, "%", "", "all") & "%" })) {
            var m = variables.app.util.fromJson(r.meta, {});
            if (isStruct(m) && (m.grandranker.guid ?: "") == arguments.guid) return variables.app.content.getPost(r.id);
        }
        var byTitle = db.row("SELECT id, meta FROM {posts} WHERE type = 'post' AND title = :t", { t: arguments.title });
        if (!isNull(local.byTitle) && !structKeyExists(variables.app.util.fromJson(byTitle.meta, {}), "grandranker")) return variables.app.content.getPost(byTitle.id);
        return javacast("null", "");
    }

    private void function featuredImage(required numeric postId, required string imageUrl, required string title) {
        var app = variables.app;
        var p = app.content.getPost(arguments.postId);
        var meta = app.content.meta(p);
        if ((meta.grandranker.image ?: "") == arguments.imageUrl && val(p.featured_media_id)) return;
        var mediaId = download(arguments.imageUrl, val(p.author_id), arguments.title);
        meta.grandranker.image = arguments.imageUrl;
        meta.grandranker.featuredId = mediaId;
        app.db.update("posts", arguments.postId, { featured_media_id: mediaId, meta: serializeJSON(meta) });
    }

    // ---------------------------------------------------------------- removing for good

    /** The posts brought in from the feed, newest first: [{id, title, status, published_at, updated_at, slug, type}]. */
    public array function importedPosts() {
        var out = [];
        for (var r in variables.app.db.rows("SELECT id, meta FROM {posts} WHERE type = 'post' AND meta LIKE '%""grandranker""%' ORDER BY id DESC")) {
            var m = variables.app.util.fromJson(r.meta, {});
            if (!isStruct(m) || !isStruct(m.grandranker ?: "")) continue;
            var p = variables.app.content.getPost(r.id);
            if (!isNull(local.p)) arrayAppend(out, p);
        }
        return out;
    }

    /**
     * Deletes a post brought in from the feed for good, with the pictures the import copied for it (when nothing else
     * uses them). The next import brings the article in again, as new. Returns how many pictures went.
     */
    public numeric function purge(required numeric postId) {
        var app = variables.app;
        var p = app.content.getPost(arguments.postId);
        if (isNull(local.p)) return 0;
        var g = app.content.meta(p).grandranker ?: "";
        if (!isStruct(g)) throw(type = "DotCFPress.Invalid", message = "That post wasn't brought in from GrandRanker.");
        var ids = [];
        if (isStruct(g.media ?: "")) for (var u in g.media) arrayAppend(ids, val(g.media[u]));
        if (val(g.featuredId ?: 0)) arrayAppend(ids, val(g.featuredId));
        else if (len(g.image ?: "") && val(p.featured_media_id)) arrayAppend(ids, val(p.featured_media_id));
        app.content.deletePermanently(p.id);
        app.db.forgetCache();
        var gone = 0;
        for (var id in ids) {
            if (id <= 0 || isNull(app.media.get(id))) continue;
            if (app.media.usage(id).total > 0) continue;
            app.media.delete(id);
            gone++;
        }
        return gone;
    }

    // ---------------------------------------------------------------- the structured data

    public void function printSchema(struct ctx = {}, any dp = "") {
        if (setting("schema") != true || !listFind("single,page", arguments.ctx.route.type ?: "")) return;
        var p = arguments.ctx.post ?: {};
        if (!isStruct(p) || structIsEmpty(p)) return;
        var g = variables.app.content.meta(p).grandranker ?: {};
        // Pictures brought into the media library are stored as site paths ("/uploads/…"); schema.org wants full addresses.
        var base = reReplace(variables.app.siteUrl(), "/+$", "");
        for (var json in g.schema ?: []) {
            if (!isJSON(json)) continue;
            var out = reReplaceNoCase(serializeJSON(deserializeJSON(json)), '"(url|contentUrl|thumbnailUrl|image)":"/uploads/', '"\1":"' & base & '/uploads/', "all");
            // "</" can't end the script early.
            writeOutput('<script type="application/ld+json">' & replace(out, "</", "<\/", "all") & '</script>' & chr(10));
        }
    }

}
