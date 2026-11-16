/**
 * GrandRanker feed importer: reads a GrandRanker RSS feed and makes each article a post (its text, featured image and
 * structured data), on its own every hour, twice a day or once a day, or at once from its page in Plugins.
 *
 *   action  template_redirect  when it is time, imports in the background (the visitor isn't kept waiting)
 *   action  head               prints the article's schema.org JSON-LD on its post
 *
 * An article is known by its guid (kept in the post's meta, "grandranker"); one already brought in is skipped, or
 * updated when "update" is on and the feed changed it. A post in the trash is never brought back.
 */
component extends="core.PluginBase" {

    variables.hours = { hourly: 1, twicedaily: 12, daily: 24 };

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

    private string function childText(required any node, required string name) {
        for (var c in arguments.node.xmlChildren) if (lCase(listLast(c.xmlName, ":")) == lCase(arguments.name)) return trim(c.xmlText & (c.xmlCData ?: ""));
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
            if (existing.status == "trash") { row.message = "In the trash: not brought back"; return row; }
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
        if (!len(html)) { row.status = "failed"; row.message = "The article has no text"; return row; }

        var meta = isNull(local.existing) ? {} : app.content.meta(existing);
        meta.grandranker = { guid: arguments.item.guid, hash: fingerprint, source: arguments.item.link, schema: schema };
        var input = { id: isNull(local.existing) ? 0 : existing.id, type: "post", title: title, content: html, excerpt: util.stripHtml(arguments.item.description), meta: meta };
        if (isNull(local.existing)) {
            input.status = setting("postStatus") == "draft" ? "draft" : "published";
            var slug = listLast(reReplace(reReplace(arguments.item.link, "^https?://[^/]+", ""), "/+$", ""), "/");
            if (len(slug)) input.slug = slug;
            // A date still to come would schedule the post.
            if (isDate(arguments.item.date) && arguments.item.date <= now()) input.published_at = util.dbDate(arguments.item.date);
            var cat = len(trim(setting("category") ?: "")) ? app.content.getTerm("category", trim(setting("category"))) : javacast("null", "");
            if (!isNull(local.cat)) input.categories = [cat.id];
            var author = app.db.scalar("SELECT id FROM {users} WHERE role = 'admin' ORDER BY id", {}, 0);
            input.author_id = val(author);
        }
        var id = app.content.save(input, val(input.author_id ?: 0));
        row.postId = id;
        row.status = isNull(local.existing) ? "imported" : "updated";
        row.message = isNull(local.existing) ? (input.status == "published" ? "Published" : "Saved as a draft") : "Updated from the feed";

        if (setting("featuredImage") == true && len(arguments.item.image)) {
            try { featuredImage(id, arguments.item.image, title); }
            catch (any e) { row.message &= " (the featured image failed: #e.message#)"; }
        }
        return row;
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
        var name = listFirst(listLast(reReplace(arguments.imageUrl, "[?##].*$", ""), "/"), "?");
        if (!reFindNoCase("\.(jpe?g|png|gif|webp)$", name)) name &= ".jpg";
        var temp = getTempDirectory() & "gr-" & lCase(left(replace(createUUID(), "-", "", "all"), 12)) & "-" & name;
        cfhttp(url = arguments.imageUrl, method = "get", timeout = 60, getAsBinary = "yes", redirect = true, result = "local.img");
        if (val(listFirst(local.img.statusCode ?: "0", " ")) != 200) throw(type = "DotCFPress.Invalid", message = "the image answered #local.img.statusCode ?: 'nothing'#");
        fileWrite(temp, local.img.fileContent);
        try {
            var mid = app.media.importFile(temp, name, val(p.author_id), { title: arguments.title, alt: arguments.title });
        } finally {
            if (fileExists(temp)) fileDelete(temp);
        }
        meta.grandranker.image = arguments.imageUrl;
        app.db.update("posts", arguments.postId, { featured_media_id: mid, meta: serializeJSON(meta) });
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
