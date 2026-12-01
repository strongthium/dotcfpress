/**
 * Posts and pages, categories and tags, and redirects. Statuses: draft, published (scheduled when its date is still
 * ahead), trash. Slugs are unique across posts and pages so a path names one thing.
 */
component {

    variables.postFields = "type,status,slug,title,content,excerpt,author_id,parent_id,menu_order,template,featured_media_id,"
        & "seo_title,seo_description,focus_keyword,canonical,noindex,published_at,blocks,meta";

    public any function init(required any app) {
        variables.app = arguments.app;
        return this;
    }

    // ---------------------------------------------------------------- reading

    /** A post by id. Read once per request: menus, links, parents and listings ask for the same ones again. */
    public any function getPost(required numeric id) {
        var cache = variables.app.db.cache("posts");
        var key = int(arguments.id);
        if (!structKeyExists(cache, key)) {
            var p = variables.app.db.row("SELECT * FROM {posts} WHERE id = :id", { id: { value: key, cfsqltype: "integer" } });
            cache[key] = isNull(local.p) ? false : p;
        }
        return isStruct(cache[key]) ? cache[key] : javacast("null", "");
    }

    /** Reads the posts not yet read in this request in one query, so getPost() on any of them costs nothing. */
    public void function preloadPosts(required array ids) {
        var cache = variables.app.db.cache("posts");
        var missing = [];
        for (var id in arguments.ids) if (val(id) > 0 && !structKeyExists(cache, int(id)) && !arrayFind(missing, int(id))) arrayAppend(missing, int(id));
        if (!arrayLen(missing)) return;
        for (var p in variables.app.db.rows("SELECT * FROM {posts} WHERE id IN (:ids)", { ids: { value: arrayToList(missing), list: true, cfsqltype: "integer" } }))
            cache[int(p.id)] = p;
        for (var m in missing) if (!structKeyExists(cache, m)) cache[m] = false;
    }

    /**
     * What a listing's items need besides themselves, read for all of them at once: their featured images and, when
     * addresses hold the category (/%category%/%postname%/), their categories. A page of ten posts then costs three
     * queries, not thirty.
     */
    public void function prime(required array posts) {
        if (!arrayLen(arguments.posts)) return;
        var cache = variables.app.db.cache("posts");
        var listed = variables.app.db.cache("listed");
        var ids = [];
        var media = [];
        for (var p in arguments.posts) {
            cache[int(p.id)] = p;
            listed[int(p.id)] = true;
            arrayAppend(ids, p.id);
            if (val(p.featured_media_id ?: 0) > 0) arrayAppend(media, p.featured_media_id);
        }
        variables.app.media.preload(media);
        if (findNoCase("%category%", variables.app.options.get("site.permalinks", ""))) preloadTerms(ids, "category");
    }

    public any function getBySlug(required string slug, string type = "") {
        var sql = "SELECT * FROM {posts} WHERE slug = :slug AND status <> 'trash'";
        var params = { slug: lCase(arguments.slug) };
        if (len(arguments.type)) { sql &= " AND type = :type"; params.type = arguments.type; }
        return variables.app.db.row(sql, params);
    }

    /** A published page at parent/child/…, checking every parent. */
    public any function getPageByPath(required array segments) {
        var n = arrayLen(arguments.segments);
        var page = variables.app.db.row("SELECT * FROM {posts} WHERE slug = :slug AND type = 'page' AND status = 'published'", { slug: lCase(arguments.segments[n]) });
        if (isNull(local.page)) return javacast("null", "");
        var p = page;
        for (var i = n - 1; i >= 1; i--) {
            if (val(p.parent_id) == 0) return javacast("null", "");
            p = getPost(p.parent_id);
            if (isNull(local.p) || lCase(p.slug) != lCase(arguments.segments[i])) return javacast("null", "");
        }
        return val(p.parent_id) == 0 ? page : javacast("null", "");
    }

    /**
     * Posts by type (post, page, any), status (published: and not in the future; any: all but trash), termId,
     * authorId, parentId, search, page, perPage, order. Returns {items, total, pages}.
     */
    public struct function listPosts(struct opts = {}) {
        var o = { type: "post", status: "published", page: 1, perPage: 10, order: "" };
        structAppend(o, arguments.opts, true);
        var where = [];
        var params = {};
        // A type, a list of types, "public" (every type with pages of its own) or "any".
        if (o.type == "public") o.type = arrayToList(variables.app.types.publicKeys());
        if (o.type != "any" && listLen(o.type) > 1) { arrayAppend(where, "p.type IN (:types)"); params.types = { value: o.type, list: true }; }
        else if (o.type != "any") { arrayAppend(where, "p.type = :type"); params.type = o.type; }
        if (o.status == "published") {
            arrayAppend(where, "p.status = 'published' AND p.published_at <= :now");
            params.now = variables.app.util.dbDate();
        } else if (o.status == "any") {
            arrayAppend(where, "p.status <> 'trash'");
        } else if (o.status == "scheduled") {
            arrayAppend(where, "p.status = 'published' AND p.published_at > :now");
            params.now = variables.app.util.dbDate();
        } else {
            arrayAppend(where, "p.status = :status");
            params.status = o.status;
        }
        // termId: the term and the terms under it; termIds: any of these.
        var termIds = isArray(o.termIds ?: "") ? duplicate(o.termIds) : [];
        if (val(o.termId ?: 0) > 0) for (var tid in withChildren(val(o.termId))) arrayAppend(termIds, tid);
        if (arrayLen(termIds)) {
            arrayAppend(where, "p.id IN (SELECT post_id FROM {post_terms} WHERE term_id IN (:terms))");
            params.terms = { value: arrayToList(termIds), list: true, cfsqltype: "integer" };
        }
        if (isArray(o.ids ?: "") && arrayLen(o.ids)) {
            arrayAppend(where, "p.id IN (:ids)");
            params.ids = { value: arrayToList(o.ids), list: true, cfsqltype: "integer" };
        }
        if (val(o.authorId ?: 0) > 0) { arrayAppend(where, "p.author_id = :author"); params.author = { value: o.authorId, cfsqltype: "integer" }; }
        if (structKeyExists(o, "parentId")) { arrayAppend(where, "p.parent_id = :parent"); params.parent = { value: o.parentId, cfsqltype: "integer" }; }
        if (len(trim(o.search ?: ""))) {
            arrayAppend(where, "(p.title LIKE :q OR p.content LIKE :q OR p.excerpt LIKE :q)");
            params.q = "%" & replaceList(trim(o.search), "%,_", "") & "%";
        }
        var whereSql = arrayLen(where) ? " WHERE " & arrayToList(where, " AND ") : "";
        var order = len(o.order) ? o.order : (o.type == "page" ? "p.menu_order, p.title" : (listFind("portfolio,testimonial", o.type) ? "p.menu_order, p.published_at DESC, p.id DESC" : "p.published_at DESC, p.id DESC"));
        if (!reFindNoCase("^[a-z_., ]+$", order)) order = "p.published_at DESC";
        // sort: a column of the administration's lists, in dir (asc or desc), in place of order.
        if (len(o.sort ?: "")) order = sortOrder(o.sort, o.dir ?: "asc", order);
        var total = val(variables.app.db.scalar("SELECT COUNT(*) FROM {posts} p" & whereSql, params, 0));
        var perPage = max(1, val(o.perPage));
        var page = max(1, val(o.page));
        params.limit = { value: perPage, cfsqltype: "integer" };
        params.offset = { value: (page - 1) * perPage, cfsqltype: "integer" };
        var items = total == 0 ? [] : variables.app.db.rows("SELECT p.* FROM {posts} p" & whereSql & " ORDER BY " & order & " LIMIT :limit OFFSET :offset", params);
        prime(items);
        return { items: items, total: total, pages: max(1, ceiling(total / perPage)), page: page };
    }

    /**
     * ORDER BY for a column of the administration's lists: title, status, reading, date or terms:<taxonomy> (the first
     * of the item's terms; items without one come last). Anything else keeps fallback.
     */
    private string function sortOrder(required string key, string dir = "asc", string fallback = "p.published_at DESC") {
        var d = arguments.dir == "desc" ? "DESC" : "ASC";
        var date = "COALESCE(NULLIF(p.published_at, ''), p.updated_at)";
        switch (arguments.key) {
            case "title": return "LOWER(p.title) #d#, p.id #d#";
            // Drafts, published, scheduled, trash: as the list's badges read.
            case "status": return "CASE WHEN p.status = 'draft' THEN 1 WHEN p.status = 'published' AND p.published_at > '#variables.app.util.dbDate()#' THEN 3 WHEN p.status = 'published' THEN 2 ELSE 4 END #d#, #date# DESC";
            case "reading": return "p.word_count #d#, LOWER(p.title)";
            case "date": return "#date# #d#, p.id #d#";
        }
        var tax = listLen(arguments.key, ":") == 2 && listFirst(arguments.key, ":") == "terms" ? listLast(arguments.key, ":") : "";
        if (reFind("^[a-z0-9_-]+$", tax)) {
            var first = "(SELECT MIN(LOWER(t.name)) FROM {post_terms} pt JOIN {terms} t ON t.id = pt.term_id WHERE pt.post_id = p.id AND t.taxonomy = '#tax#')";
            return "#first# IS NULL, #first# #d#, LOWER(p.title)";
        }
        return arguments.fallback;
    }

    public struct function counts(string type = "post") {
        var out = { all: 0, published: 0, draft: 0, scheduled: 0, trash: 0 };
        var now = variables.app.util.dbDate();
        for (var r in variables.app.db.rows("SELECT status, CASE WHEN status = 'published' AND published_at > :now THEN 1 ELSE 0 END AS future, COUNT(*) AS n FROM {posts} WHERE type = :type GROUP BY status, CASE WHEN status = 'published' AND published_at > :now THEN 1 ELSE 0 END",
            { type: arguments.type, now: now })) {
            var key = r.status == "published" && r.future == 1 ? "scheduled" : r.status;
            if (structKeyExists(out, key)) out[key] += r.n;
            if (r.status != "trash") out.all += r.n;
        }
        return out;
    }

    /** Published posts sharing the most categories and tags with this one. */
    public array function related(required struct post, numeric count = 3) {
        var params = { id: { value: arguments.post.id, cfsqltype: "integer" }, now: variables.app.util.dbDate(), n: { value: arguments.count, cfsqltype: "integer" }, type: arguments.post.type };
        var rows = variables.app.db.rows("
            SELECT p.*, COUNT(*) AS shared FROM {posts} p
            JOIN {post_terms} pt ON pt.post_id = p.id
            WHERE pt.term_id IN (SELECT term_id FROM {post_terms} WHERE post_id = :id)
              AND p.id <> :id AND p.type = :type AND p.status = 'published' AND p.published_at <= :now
            GROUP BY p.id ORDER BY shared DESC, p.published_at DESC LIMIT :n", params);
        prime(rows);
        if (arrayLen(rows) < arguments.count) {
            var more = listPosts({ type: arguments.post.type, perPage: arguments.count + 1 }).items;
            for (var m in more) {
                if (arrayLen(rows) >= arguments.count) break;
                if (m.id != arguments.post.id && !arrayLen(arrayFilter(rows, function(r) { return r.id == m.id; }))) arrayAppend(rows, m);
            }
        }
        return rows;
    }

    /** The published post before (older) or after (newer) this one. */
    public any function adjacent(required struct post, boolean newer = false) {
        var op = arguments.newer ? ">" : "<";
        var dir = arguments.newer ? "ASC" : "DESC";
        return variables.app.db.row("SELECT * FROM {posts} WHERE type = :type AND status = 'published' AND published_at <= :now AND (published_at #op# :d OR (published_at = :d AND id #op# :id)) ORDER BY published_at #dir#, id #dir#",
            { now: variables.app.util.dbDate(), d: arguments.post.published_at, type: arguments.post.type, id: { value: arguments.post.id, cfsqltype: "integer" } });
    }

    // ---------------------------------------------------------------- writing

    /** Creates (no id) or updates a post or page; returns its id. */
    public numeric function save(required struct input, numeric userId = 0) {
        var app = variables.app;
        var util = app.util;
        var id = val(arguments.input.id ?: 0);
        var before = id > 0 ? getPost(id) : javacast("null", "");
        var data = {};
        for (var f in listToArray(variables.postFields)) if (structKeyExists(arguments.input, f)) data[f] = arguments.input[f];

        if (isNull(local.before)) {
            id = 0;
            structAppend(data, { type: "post", status: "draft", title: "", content: "", excerpt: "", author_id: arguments.userId,
                parent_id: 0, menu_order: 0, template: "", featured_media_id: 0, seo_title: "", seo_description: "", focus_keyword: "",
                canonical: "", noindex: 0, published_at: "" }, false);
        }
        if (structKeyExists(data, "type") && !app.types.exists(data.type)) data.type = "post";
        // Fields of the type (a project's gallery and details, a post's format…), kept as JSON.
        if (structKeyExists(data, "meta")) data.meta = isStruct(data.meta) ? serializeJSON(data.meta) : (isJSON(data.meta) ? data.meta : "{}");
        if (structKeyExists(data, "status") && !listFind("draft,published,trash", data.status)) data.status = "draft";
        if (structKeyExists(data, "noindex")) data.noindex = data.noindex == true || data.noindex == 1 ? 1 : 0;
        for (var n in ["author_id", "parent_id", "menu_order", "featured_media_id"]) if (structKeyExists(data, n)) data[n] = val(data[n]);
        if (structKeyExists(data, "title")) data.title = trim(data.title);
        // A page builder layout makes the content; an empty one (the classic editor) leaves it as written.
        // The site's own links point at their canonical addresses (no /blog/<slug>, no redirect on the way).
        if (structKeyExists(data, "content")) data.content = canonicalLinks(data.content);
        if (structKeyExists(data, "blocks") && len(data.blocks)) data.blocks = canonicalLinks(isSimpleValue(data.blocks) ? data.blocks : serializeJSON(data.blocks), true);
        if (structKeyExists(data, "blocks")) {
            var layout = app.blocks.parse(data.blocks);
            if (isNull(local.layout)) data.blocks = "";
            else {
                data.blocks = serializeJSON(layout);
                data.content = app.blocks.toHtml(layout);
            }
        }

        var isNew = isNull(local.before);
        // The address it had, read before its categories change (it may hold one).
        var oldPath = !isNew && before.status == "published" && app.options.get("seo.autoRedirects", true) ? app.router.postPath(before) : "";
        var title = data.title ?: (isNull(local.before) ? "" : before.title);
        if (structKeyExists(data, "slug") || isNull(local.before)) {
            var wanted = util.slugify(len(trim(data.slug ?: "")) ? data.slug : (len(title) ? title : "untitled"));
            data.slug = uniqueSlug(wanted, id, data.type ?: (isNull(local.before) ? "post" : before.type));
        }
        var status = data.status ?: (isNull(local.before) ? "draft" : before.status);
        if (structKeyExists(data, "published_at")) {
            var d = data.published_at;
            data.published_at = len(trim(d)) && isDate(d) ? util.dbDate(parseDateTime(d)) : "";
        }
        if (status == "published" && !len(data.published_at ?: (isNull(local.before) ? "" : before.published_at))) data.published_at = util.dbDate();

        if (structKeyExists(data, "content")) {
            var metrics = app.readability.measure(data.content);
            data.word_count = metrics.words;
            data.reading_minutes = metrics.minutes;
            // An analysis by the AI is kept until the content changes.
            if (isNull(local.before) || before.content != data.content || !len(before.reading_level)) {
                data.reading_level = metrics.level;
                data.reading_grade = metrics.grade;
                data.analysis = serializeJSON({ source: "internal", metrics: metrics });
            }
        }
        data.updated_at = util.dbDate();

        // The row, its categories and tags, and the redirect from its old address: one commit.
        var input = arguments.input;
        var self = this;
        id = app.db.atomic(function() {
            var postId = id;
            if (isNew) {
                data.created_at = data.updated_at;
                postId = app.db.insert("posts", data);
            } else {
                app.db.update("posts", postId, data);
            }
            if (structKeyExists(input, "categories")) self.setTerms(postId, "category", input.categories);
            if (structKeyExists(input, "tags")) self.setTerms(postId, "tag", input.tags);
            if (isStruct(input.terms ?: ""))
                for (var tax in input.terms) if (app.types.taxonomyExists(tax)) self.setTerms(postId, tax, input.terms[tax]);
            // A published address that changed keeps working: the old one redirects (301) to the new.
            if (len(oldPath)) {
                var newPath = app.router.postPath(self.getPost(postId));
                if (oldPath != newPath && oldPath != "/") self.addRedirect(oldPath, newPath, 301);
            }
            // The SEO score the dashboard sorts by (the editor's checks, kept with the post).
            app.db.update("posts", postId, { seo_score: self.seoScore(self.getPost(postId)) });
            return postId;
        });

        var after = getPost(id);
        app.hooks.doAction("post_saved", { post: after, previous: isNull(local.before) ? {} : before });
        // Settings, Writing: analysed by the AI when it is first published.
        if (after.status == "published" && (isNull(local.before) || before.status != "published") && app.options.get("content.autoAnalyze", true)
            && app.options.get("content.analysis", "internal") == "ai" && app.llm.isConfigured()) {
            try { app.ai.analyzePost(id); } catch (any e) { cflog(file = "dotcfpress", type = "warning", text = "Analysing post #id# failed: #e.message#"); }
        }
        return id;
    }

    /**
     * A copy of a post, page or any other type as a new draft (like "Duplicate" in WordPress): its content and page
     * builder layout as they are, excerpt, fields, featured image, template, parent, order, SEO fields and terms.
     * The copy gets "(copy)" after the title, its own address, no publish date, and userId as its author.
     * Returns the new id.
     */
    public numeric function duplicate(required numeric id, numeric userId = 0) {
        var app = variables.app;
        var src = getPost(arguments.id);
        if (isNull(local.src)) throw(type = "DotCFPress.Invalid", message = "That item no longer exists.");
        var input = { status: "draft", author_id: arguments.userId > 0 ? arguments.userId : src.author_id,
                      title: (len(src.title) ? src.title : "(no title)") & " (copy)", published_at: "", terms: {} };
        // Its own address (made from the new title) and canonical; everything else as the original has it.
        for (var f in listToArray("type,content,excerpt,parent_id,menu_order,template,featured_media_id,seo_title,seo_description,focus_keyword,noindex,meta"))
            input[f] = src[f] ?: "";
        for (var tax in app.types.get(src.type).taxonomies)
            input.terms[tax] = arrayMap(termsOf(src.id, tax), function(t) { return t.id; });
        // The layout is copied as it is, after the save: saving a layout rebuilds the content from it, and the
        // original's content may have been edited since (alt text, links), which the copy keeps.
        var newId = save(input, arguments.userId);
        if (len(src.blocks ?: "")) app.db.update("posts", newId, { blocks: src.blocks });
        app.hooks.doAction("post_duplicated", { post: getPost(newId), source: src });
        return newId;
    }

    /** 0 to 100 from the editor's SEO checks (Seo.analyze): a good check counts 1, one to improve ½, a problem 0. */
    public numeric function seoScore(required struct post) {
        var checks = variables.app.seo.analyze(arguments.post);
        if (!arrayLen(checks)) return 100;
        var points = 0;
        for (var c in checks) points += c.status == "good" ? 1 : (c.status == "ok" ? 0.5 : 0);
        return round(points / arrayLen(checks) * 100);
    }

    /** Scores posts saved before scores were kept (at most limit of them, so a request stays short); returns how many. */
    public numeric function scoreMissing(numeric limit = 2000) {
        var db = variables.app.db;
        var todo = db.rows("SELECT * FROM {posts} WHERE seo_score < 0 AND status <> 'trash' ORDER BY id LIMIT :n", { n: { value: arguments.limit, cfsqltype: "integer" } });
        if (!arrayLen(todo)) return 0;
        var self = this;
        db.atomic(function() {
            for (var p in todo) db.update("posts", p.id, { seo_score: self.seoScore(p) });
        });
        return arrayLen(todo);
    }

    /**
     * Published posts and pages that need work, worst first: an SEO score under seoTarget, or a reading grade above
     * maxGrade (text written for readers older than the site's). {items: [{id, type, title, score, grade, level, reasons}], total}.
     * Worst first, or sorted by title, seo or reading (dir asc or desc) with the lowest SEO score first among equals.
     */
    public struct function needsAttention(numeric seoTarget = 70, numeric maxGrade = 10, numeric limit = 12, string sort = "", string dir = "asc") {
        scoreMissing();
        var types = variables.app.types.publicKeys();
        var rows = variables.app.db.rows("SELECT id, type, title, slug, seo_score, reading_grade, reading_level, word_count, updated_at FROM {posts}
            WHERE status = 'published' AND type IN (:types)", { types: { value: arrayToList(types), list: true } });
        var out = [];
        for (var r in rows) {
            var grade = val(reReplace(r.reading_grade ?: "", "[^0-9.]", "", "all"));
            var reasons = [];
            var lowSeo = r.seo_score >= 0 && r.seo_score < arguments.seoTarget;
            // Grades mean little on a page with only a few words (a gallery, a contact page).
            var hard = grade > arguments.maxGrade && val(r.word_count) >= 80;
            if (lowSeo) arrayAppend(reasons, "seo");
            if (hard) arrayAppend(reasons, "reading");
            if (!arrayLen(reasons)) continue;
            arrayAppend(out, { id: r.id, type: r.type, title: len(r.title) ? r.title : "(no title)", score: r.seo_score, grade: grade,
                level: r.reading_level, reasons: reasons,
                // Worst first: the score's shortfall plus how far the grade is over.
                weight: (lowSeo ? arguments.seoTarget - r.seo_score : 0) + (hard ? (grade - arguments.maxGrade) * 5 : 0) });
        }
        var key = listFind("title,seo,reading", arguments.sort) ? arguments.sort : "";
        var sign = arguments.dir == "desc" ? -1 : 1;
        arraySort(out, function(a, b) {
            var c = 0;
            switch (key) {
                case "title": c = sign * compareNoCase(a.title, b.title); break;
                case "seo": c = sign * sgn(a.score - b.score); break;
                case "reading": c = sign * sgn(a.grade - b.grade); break;
                default: c = sgn(b.weight - a.weight);
            }
            // Then the worst SEO score first, whichever way the column runs.
            if (c == 0 && key != "seo") c = sgn(a.score - b.score);
            if (c == 0) c = compareNoCase(a.title, b.title);
            return c;
        });
        return { items: arrayLen(out) > arguments.limit ? arraySlice(out, 1, arguments.limit) : out, total: arrayLen(out) };
    }

    public void function setStatus(required numeric id, required string status) {
        if (!listFind("draft,published,trash", arguments.status)) return;
        var data = { status: arguments.status, updated_at: variables.app.util.dbDate() };
        var p = getPost(arguments.id);
        if (!isNull(local.p) && arguments.status == "published" && !len(p.published_at)) data.published_at = data.updated_at;
        variables.app.db.update("posts", arguments.id, data);
    }

    public void function deletePermanently(required numeric id) {
        variables.app.db.query("DELETE FROM {post_terms} WHERE post_id = :id", { id: { value: arguments.id, cfsqltype: "integer" } });
        variables.app.db.delete("posts", arguments.id);
        variables.app.hooks.doAction("post_deleted", { id: arguments.id });
    }

    /**
     * A slug no other item at the same kind of address has: posts and pages share the site's root, other types have their
     * own (a page and a project may both be "bathroom": /bathroom/ and /portfolio-item/bathroom/).
     */
    public string function uniqueSlug(required string slug, numeric exceptId = 0, string type = "post") {
        var base = arguments.slug;
        var reserved = "dp-admin,category,tag,author,search,feed,rss,page,uploads,themes,plugins,core,index.cfm,sitemap.xml,robots.txt,llms.txt";
        var custom = !listFind("post,page", arguments.type);
        if (!custom) for (var t in variables.app.types.list()) if (len(t.base)) reserved = listAppend(reserved, t.base);
        if (!custom) for (var x in variables.app.types.taxonomyList()) if (len(x.base)) reserved = listAppend(reserved, x.base);
        var scope = custom ? "type = :type" : "type IN ('post', 'page')";
        var candidate = base;
        var n = 1;
        while (true) {
            var taken = listFindNoCase(reserved, candidate)
                || variables.app.db.scalar("SELECT COUNT(*) FROM {posts} WHERE slug = :s AND id <> :id AND " & scope, { s: candidate, id: { value: arguments.exceptId, cfsqltype: "integer" }, type: arguments.type }, 0) > 0;
            if (!taken) return candidate;
            n++;
            candidate = base & "-" & n;
        }
        return candidate;
    }

    // ---------------------------------------------------------------- categories and tags

    /** A post's fields as a struct ({} when it has none). */
    public struct function meta(required struct post) {
        var m = variables.app.util.fromJson(arguments.post.meta ?: "", {});
        return isStruct(m) ? m : {};
    }

    /** The service pages a testimonial is about: meta.service holds one page id or several. */
    public array function serviceIds(required struct post) { return serviceIdsOf(meta(arguments.post).service ?: []); }

    /** Page ids from a meta.service value: one id, a list or an array. */
    public array function serviceIdsOf(any value = []) {
        var out = [];
        for (var x in isArray(arguments.value) ? arguments.value : listToArray(toString(arguments.value))) {
            var n = int(val(x));
            if (n > 0 && !arrayFind(out, n)) arrayAppend(out, n);
        }
        return out;
    }

    /** The term and every term under it (for listings of a hierarchical taxonomy). */
    public array function withChildren(required numeric termId) {
        // Every term's parent in one query (a taxonomy is small), then the tree walked in memory.
        var children = variables.app.db.cache("termChildren");
        if (structIsEmpty(children)) {
            children[0] = [];
            for (var r in variables.app.db.rows("SELECT id, parent_id FROM {terms}")) {
                if (!structKeyExists(children, r.parent_id)) children[r.parent_id] = [];
                arrayAppend(children[r.parent_id], r.id);
            }
        }
        var out = [arguments.termId];
        var queue = [arguments.termId];
        for (var guard = 0; arrayLen(queue) && guard < 500; guard++) {
            var parent = queue[1];
            arrayDeleteAt(queue, 1);
            for (var c in children[parent] ?: []) {
                if (!arrayFind(out, c)) { arrayAppend(out, c); arrayAppend(queue, c); }
            }
        }
        return out;
    }

    /** Terms of a taxonomy in tree order, each with depth (0 for the top). */
    public array function termTree(required string taxonomy, boolean withCounts = false) {
        var all = listTerms(arguments.taxonomy, arguments.withCounts);
        var out = [];
        var add = function(parentId, depth) {
            for (var t in all) {
                if (val(t.parent_id) != parentId) continue;
                t.depth = depth;
                arrayAppend(out, t);
                if (depth < 6) add(t.id, depth + 1);
            }
        };
        add(0, 0);
        // Terms whose parent is gone.
        for (var t in all) if (!structKeyExists(t, "depth")) { t.depth = 0; arrayAppend(out, t); }
        return out;
    }

    public array function listTerms(required string taxonomy, boolean withCounts = false) {
        if (!arguments.withCounts)
            return variables.app.db.rows("SELECT * FROM {terms} WHERE taxonomy = :t ORDER BY name", { t: arguments.taxonomy });
        return variables.app.db.rows("
            SELECT t.*, (SELECT COUNT(*) FROM {post_terms} pt JOIN {posts} p ON p.id = pt.post_id
                         WHERE pt.term_id = t.id AND p.status = 'published' AND p.published_at <= :now) AS post_count
            FROM {terms} t WHERE t.taxonomy = :t ORDER BY t.name", { t: arguments.taxonomy, now: variables.app.util.dbDate() });
    }

    public any function getTerm(required string taxonomy, required string slug) {
        return variables.app.db.row("SELECT * FROM {terms} WHERE taxonomy = :t AND slug = :s", { t: arguments.taxonomy, s: lCase(arguments.slug) });
    }

    public any function getTermById(required numeric id) {
        return variables.app.db.row("SELECT * FROM {terms} WHERE id = :id", { id: { value: arguments.id, cfsqltype: "integer" } });
    }

    /** A post's terms of one taxonomy, by name. Read once per request (addresses with %category% ask on every link). */
    public array function termsOf(required numeric postId, required string taxonomy) {
        var cache = variables.app.db.cache("terms:" & arguments.taxonomy);
        var key = int(arguments.postId);
        // A post of a listing: its neighbours will ask too (a card each), so read the terms of all of them at once.
        var listed = variables.app.db.cache("listed");
        if (!structKeyExists(cache, key) && structKeyExists(listed, key)) preloadTerms(structKeyArray(listed), arguments.taxonomy);
        if (!structKeyExists(cache, key))
            cache[key] = variables.app.db.rows("SELECT t.* FROM {terms} t JOIN {post_terms} pt ON pt.term_id = t.id WHERE pt.post_id = :id AND t.taxonomy = :t ORDER BY t.name",
                { id: { value: key, cfsqltype: "integer" }, t: arguments.taxonomy });
        return cache[key];
    }

    /** The terms of many posts in one query, for termsOf() to answer from. */
    public void function preloadTerms(required array postIds, required string taxonomy) {
        var cache = variables.app.db.cache("terms:" & arguments.taxonomy);
        var missing = [];
        for (var id in arguments.postIds) if (!structKeyExists(cache, int(id)) && !arrayFind(missing, int(id))) arrayAppend(missing, int(id));
        if (!arrayLen(missing)) return;
        for (var m in missing) cache[m] = [];
        for (var r in variables.app.db.rows("SELECT pt.post_id AS dp_post_id, t.* FROM {post_terms} pt JOIN {terms} t ON t.id = pt.term_id WHERE pt.post_id IN (:ids) AND t.taxonomy = :t ORDER BY t.name",
            { ids: { value: arrayToList(missing), list: true, cfsqltype: "integer" }, t: arguments.taxonomy })) {
            var owner = int(r.dp_post_id);
            structDelete(r, "dp_post_id");
            // Each post's own list (arrays are copied on assignment, so append through the cache).
            arrayAppend(cache[owner], r);
        }
    }

    /** Sets a post's terms of one taxonomy from ids or names (names that don't exist yet are created). */
    public void function setTerms(required numeric postId, required string taxonomy, any values = []) {
        var ids = [];
        for (var v in variables.app.util.splitList(arguments.values)) {
            var id = 0;
            if (isNumeric(v)) {
                id = val(v);
            } else {
                var existing = variables.app.db.row("SELECT id FROM {terms} WHERE taxonomy = :t AND (slug = :s OR LOWER(name) = :n)",
                    { t: arguments.taxonomy, s: variables.app.util.slugify(v), n: lCase(v) });
                id = isNull(local.existing) ? saveTerm({ taxonomy: arguments.taxonomy, name: v }) : existing.id;
            }
            if (id > 0 && !arrayFind(ids, id)) arrayAppend(ids, id);
        }
        // Only what changed is written: saving a post with the same categories writes nothing here.
        var current = arrayMap(variables.app.db.rows("SELECT pt.term_id FROM {post_terms} pt JOIN {terms} t ON t.id = pt.term_id WHERE pt.post_id = :p AND t.taxonomy = :t",
            { p: { value: arguments.postId, cfsqltype: "integer" }, t: arguments.taxonomy }), function(r) { return int(r.term_id); });
        var gone = arrayFilter(current, function(x) { return !arrayFind(ids, x); });
        var added = arrayFilter(ids, function(x) { return !arrayFind(current, int(x)); });
        if (arrayLen(gone))
            variables.app.db.query("DELETE FROM {post_terms} WHERE post_id = :p AND term_id IN (:gone)",
                { p: { value: arguments.postId, cfsqltype: "integer" }, gone: { value: arrayToList(gone), list: true, cfsqltype: "integer" } });
        for (var termId in added)
            variables.app.db.query("INSERT INTO {post_terms} (post_id, term_id) VALUES (:p, :t)",
                { p: { value: arguments.postId, cfsqltype: "integer" }, t: { value: termId, cfsqltype: "integer" } });
    }

    public numeric function saveTerm(required struct input) {
        var t = { taxonomy: arguments.input.taxonomy ?: "category", name: trim(arguments.input.name ?: ""),
                  description: arguments.input.description ?: "", parent_id: val(arguments.input.parent_id ?: 0) };
        if (!len(t.name)) throw(type = "DotCFPress.Invalid", message = "A name is needed");
        var slug = variables.app.util.slugify(len(trim(arguments.input.slug ?: "")) ? arguments.input.slug : t.name);
        var id = val(arguments.input.id ?: 0);
        var n = 1;
        var candidate = slug;
        while (variables.app.db.scalar("SELECT COUNT(*) FROM {terms} WHERE taxonomy = :t AND slug = :s AND id <> :id",
            { t: t.taxonomy, s: candidate, id: { value: id, cfsqltype: "integer" } }, 0) > 0) {
            n++;
            candidate = slug & "-" & n;
        }
        t.slug = candidate;
        if (id > 0) { variables.app.db.update("terms", id, t); return id; }
        return variables.app.db.insert("terms", t);
    }

    public void function deleteTerm(required numeric id) {
        variables.app.db.query("DELETE FROM {post_terms} WHERE term_id = :id", { id: { value: arguments.id, cfsqltype: "integer" } });
        variables.app.db.delete("terms", arguments.id);
    }

    // ---------------------------------------------------------------- links

    /**
     * Published posts and pages (live now) whose text links to an address (/slug/), newest change first: {id, title,
     * type, path (its own address), count (how many links)}. Linked as /slug/ or /slug, in the text or in a layout's
     * JSON (where / is written \/).
     */
    public array function linkingTo(required string path, numeric excludeId = 0, numeric limit = 50) {
        var app = variables.app;
        var path = "/" & reReplace(arguments.path, "^/+|/+$", "", "all") & "/";
        if (path == "//") return [];
        var bare = left(path, len(path) - 1);
        var rows = app.db.rows("SELECT * FROM {posts} WHERE status = 'published' AND published_at <= :now AND id <> :id"
            & " AND (content LIKE :a OR content LIKE :b OR content LIKE :c OR blocks LIKE :a OR blocks LIKE :d)"
            & " ORDER BY updated_at DESC LIMIT :n",
            { now: app.util.dbDate(), id: { value: val(arguments.excludeId), cfsqltype: "integer" }, n: { value: max(1, int(arguments.limit)), cfsqltype: "integer" },
              a: "%" & path & "%", b: "%" & bare & chr(34) & "%", c: "%" & bare & "'%", d: "%" & replace(path, "/", "\/", "all") & "%" });
        // How many links: in the text (a builder page's text is made from its layout, so the layout only when there is no text).
        var linkRe = "href=\\?[""'](https?://[^/""'\\]+)?" & reReplace(bare, "([.^$|?*+()\[\]{}\\-])", "\\\1", "all") & "/?(##[^""'\\]*)?\\?[""']";
        return arrayMap(rows, function(r) {
            var n = arrayLen(reMatchNoCase(linkRe, r.content));
            if (!n && len(r.blocks)) n = arrayLen(reMatchNoCase(linkRe, replace(r.blocks, "\/", "/", "all")));
            return { id: r.id, title: r.title, type: r.type, path: variables.app.router.postUrl(r), count: max(1, n) };
        });
    }

    /**
     * Drafts (and posts scheduled for later) that published pages already link to: their addresses show "coming soon"
     * until they are published. [{post, path, linkedFrom}], the most linked first.
     */
    public array function linkedDrafts() {
        var app = variables.app;
        var out = [];
        var rows = app.db.rows("SELECT * FROM {posts} WHERE status = 'draft' OR (status = 'published' AND published_at > :now)", { now: app.util.dbDate() });
        for (var p in rows) {
            if (!app.types.exists(p.type) || !app.types.get(p.type).public || !len(p.slug)) continue;
            var path = app.router.postPath(p);
            var from = linkingTo(path, p.id, 20);
            if (arrayLen(from)) arrayAppend(out, { post: p, path: path, linkedFrom: from });
        }
        arraySort(out, function(a, b) { return arrayLen(b.linkedFrom) - arrayLen(a.linkedFrom); });
        return out;
    }

    /**
     * The site's own links in some HTML (or a builder layout's JSON) pointed at their canonical addresses (see
     * Router.finalPath): href and src values, and in JSON the values that are a path. Links elsewhere are left alone.
     */
    public string function canonicalLinks(string text = "", boolean json = false) {
        var out = arguments.text;
        if (!len(out)) return out;
        var host = reReplaceNoCase(variables.app.siteUrl(), "^https?://(www\.)?|/.*$", "", "all");
        var own = "^(https?:)?//(www\.)?" & replace(host, ".", "\.", "all") & "(?=/|$)";
        var found = {};
        var re = createObject("java", "java.util.regex.Pattern").compile(
            arguments.json ? "(?:(?:href|src)=\\?[""']|"":\s*"")([^""'\\\s<>]+)" : "(?:href|src)\s*=\s*[""']([^""'\s<>]+)",
            2);
        var m = re.matcher(out);
        while (m.find()) found[m.group(1)] = true;
        for (var u in found) {
            var abs = reFindNoCase(own, u) > 0;
            var path = abs ? reReplaceNoCase(u, own, "") : u;
            if (abs && !len(path)) path = "/";
            if (left(path, 1) != "/" || left(path, 2) == "//") continue;
            var target = "";
            try { target = variables.app.router.finalPath(path); } catch (any e) { target = ""; }
            if (!len(target)) continue;
            var fixed = abs ? variables.app.siteUrl() & target : target;
            // Exactly that value, closed by its quote: /contact isn't touched inside /contact-us.
            out = reReplace(out, "(href|src|"":)(\s*=?\s*\\?[""'])" & reEscape(u) & "(\\?[""'])", "\1\2" & replace(fixed, "\", "\\", "all") & "\3", "all");
        }
        return out;
    }

    private string function reEscape(required string s) {
        return reReplace(arguments.s, "([\\.^$|?*+()\[\]{}])", "\\\1", "all");
    }

    // ---------------------------------------------------------------- redirects

    public any function findRedirect(required string path) {
        var p = "/" & reReplace(arguments.path, "^/+|/+$", "", "all");
        var r = variables.app.db.row("SELECT * FROM {redirects} WHERE from_path = :a OR from_path = :b", { a: p, b: p & "/" });
        if (!isNull(local.r)) variables.app.db.query("UPDATE {redirects} SET hits = hits + 1 WHERE id = :id", { id: { value: r.id, cfsqltype: "integer" } });
        return isNull(local.r) ? javacast("null", "") : r;
    }

    public void function addRedirect(required string fromPath, required string toPath, numeric code = 301) {
        var from = "/" & reReplace(trim(arguments.fromPath), "^/+", "");
        var to = trim(arguments.toPath);
        if (!reFindNoCase("^https?://", to)) to = "/" & reReplace(to, "^/+", "");
        if (from == to || !len(from)) return;
        // A chain a -> b -> c becomes a -> c; a redirect back to where something now is goes away.
        variables.app.db.query("UPDATE {redirects} SET to_path = :to WHERE to_path = :from", { to: to, from: from });
        variables.app.db.query("DELETE FROM {redirects} WHERE from_path = :to OR from_path = :from", { to: to, from: from });
        variables.app.db.insert("redirects", { from_path: from, to_path: to, code: listFind("301,302,307,308", arguments.code) ? arguments.code : 301,
            hits: 0, created_at: variables.app.util.dbDate() });
    }

    public array function listRedirects() {
        return variables.app.db.rows("SELECT * FROM {redirects} ORDER BY created_at DESC");
    }

    public void function deleteRedirect(required numeric id) { variables.app.db.delete("redirects", arguments.id); }

    // ---------------------------------------------------------------- rendering

    /** The content as visitors see it: shortcodes run, images made responsive, headings anchored, filters applied. */
    public string function render(required struct post) {
        var html = arguments.post.content;
        html = variables.app.hooks.doShortcodes(html);
        html = variables.app.media.enhanceImages(html);
        html = anchorHeadings(html);
        if (find("data-dp-toc", html)) html = fillToc(html);
        return variables.app.hooks.applyFilters("the_content", html, { post: arguments.post });
    }

    public string function excerptOf(required struct post, numeric words = 40) {
        var text = len(trim(arguments.post.excerpt ?: "")) ? arguments.post.excerpt : variables.app.util.truncateWords(variables.app.util.stripHtml(reReplace(arguments.post.content, "\[[^\]]+\]", "", "all")), arguments.words);
        return variables.app.hooks.applyFilters("the_excerpt", text, { post: arguments.post });
    }

    /** id="…" on h2-h4 without one, for the table of contents and links to a section. */
    public string function anchorHeadings(required string html) {
        var src = arguments.html;
        if (!reFindNoCase("<h[2-4]", src)) return src;
        // The page is copied once, in pieces, rather than rebuilt at every heading (a grid of cards has a hundred).
        var parts = [];
        var used = {};
        var pos = 1;
        while (true) {
            var m = reFindNoCase("<h([2-4])(\s[^>]*)?>([\s\S]*?)</h\1>", src, pos, true);
            if (m.pos[1] == 0) break;
            var attrs = m.len[3] > 0 ? mid(src, m.pos[3], m.len[3]) : "";
            if (reFindNoCase("\bid\s*=", attrs)) {
                arrayAppend(parts, mid(src, pos, m.pos[1] + m.len[1] - pos));
            } else {
                var inner = mid(src, m.pos[4], m.len[4]);
                var id = variables.app.util.slugify(variables.app.util.stripHtml(inner), 60);
                var k = id;
                var i = 1;
                while (structKeyExists(used, k)) {
                    i++;
                    k = id & "-" & i;
                }
                used[k] = true;
                var level = mid(src, m.pos[2], m.len[2]);
                if (m.pos[1] > pos) arrayAppend(parts, mid(src, pos, m.pos[1] - pos));
                arrayAppend(parts, "<h" & level & " id=""" & k & """" & attrs & ">" & inner & "</h" & level & ">");
            }
            pos = m.pos[1] + m.len[1];
        }
        if (pos <= len(src)) arrayAppend(parts, mid(src, pos, len(src) - pos + 1));
        return arrayToList(parts, "");
    }

    private string function fillToc(required string html) {
        var items = "";
        for (var h in headings(arguments.html))
            items &= '<li class="dp-toc-l#h.level#"><a href="##' & h.id & '">' & variables.app.util.e(h.text) & '</a></li>';
        return replace(arguments.html, "data-dp-toc></nav>", "data-dp-toc><ol>" & items & "</ol></nav>", "all");
    }

    /** The h2-h3 headings of rendered content: [{level, id, text}]. */
    public array function headings(required string html) {
        var out = [];
        for (var h in reMatchNoCase("<h[23][^>]*\bid=""[^""]+""[^>]*>[\s\S]*?</h[23]>", arguments.html)) {
            arrayAppend(out, {
                level: val(mid(h, 3, 1)),
                id: reReplace(h, "^[\s\S]*?\bid=""([^""]+)""[\s\S]*$", "\1"),
                text: variables.app.util.stripHtml(h)
            });
        }
        return out;
    }

    // ---------------------------------------------------------------- built-in shortcodes

    public void function registerShortcodes() {
        var h = variables.app.hooks;
        h.addShortcode("gallery", this, "scGallery");
        h.addShortcode("image", this, "scImage");
        h.addShortcode("button", this, "scButton");
        h.addShortcode("youtube", this, "scYoutube");
        h.addShortcode("toc", this, "scToc");
        h.addShortcode("posts", this, "scPosts");
    }

    /** [gallery ids="4,5,6" columns="3"] */
    public string function scGallery(struct attrs = {}) {
        var ids = variables.app.util.splitList(arguments.attrs.ids ?: "");
        var cols = min(6, max(1, val(arguments.attrs.columns ?: 3)));
        var html = '<div class="dp-gallery" style="--dp-cols:#cols#">';
        for (var id in ids) {
            var m = variables.app.media.get(val(id));
            if (isNull(local.m)) continue;
            html &= '<figure class="dp-gallery-item"><a href="#variables.app.util.attr(variables.app.media.fileUrl(m))#">'
                & variables.app.media.picture(m, { sizes: "(min-width: 60rem) #int(100 / cols)#vw, 50vw" }) & '</a>'
                & (len(m.caption) ? '<figcaption>#variables.app.util.e(m.caption)#</figcaption>' : '') & '</figure>';
        }
        return html & '</div>';
    }

    /** [image id="4" size="960" align="center" caption="…"] */
    public string function scImage(struct attrs = {}) {
        var m = variables.app.media.get(val(arguments.attrs.id ?: 0));
        if (isNull(local.m)) return "";
        var caption = arguments.attrs.caption ?: m.caption;
        var align = listFind("left,right,center,wide,full", arguments.attrs.align ?: "") ? arguments.attrs.align : "none";
        var sizes = isNumeric(arguments.attrs.size ?: "") ? "(min-width: #arguments.attrs.size#px) #arguments.attrs.size#px, 100vw" : "";
        return '<figure class="dp-image align-#align#">' & variables.app.media.picture(m, { sizes: sizes })
            & (len(caption) ? '<figcaption>#variables.app.util.e(caption)#</figcaption>' : '') & '</figure>';
    }

    /** [button url="/contact/" style="primary"]Get in touch[/button] */
    public string function scButton(struct attrs = {}, string content = "") {
        var href = arguments.attrs.url ?: "##";
        if (reFindNoCase("^\s*javascript:", href)) href = "##";
        var style = reReplace(arguments.attrs.style ?: "primary", "[^a-z-]", "", "all");
        return '<a class="dp-button dp-button-#style#" href="#variables.app.util.attr(href)#">#variables.app.util.e(variables.app.util.stripHtml(arguments.content))#</a>';
    }

    /** [youtube id="dQw4w9WgXcQ" title="…"]: no cookies until played (youtube-nocookie), lazy. */
    public string function scYoutube(struct attrs = {}) {
        var id = reReplace(arguments.attrs.id ?: "", "[^A-Za-z0-9_-]", "", "all");
        if (!len(id)) return "";
        var title = arguments.attrs.title ?: "Video";
        return '<div class="dp-embed"><iframe src="https://www.youtube-nocookie.com/embed/#id#" title="#variables.app.util.attr(title)#" loading="lazy" '
            & 'allow="accelerometer; encrypted-media; gyroscope; picture-in-picture" allowfullscreen referrerpolicy="strict-origin-when-cross-origin"></iframe></div>';
    }

    /** [toc]: links to the post's headings (filled in once the content is rendered). */
    public string function scToc(struct attrs = {}) {
        return '<nav class="dp-toc" aria-label="#variables.app.util.attr(arguments.attrs.title ?: 'Contents')#" data-dp-toc></nav>';
    }

    /** [posts count="3" category="news"] */
    public string function scPosts(struct attrs = {}) {
        var opts = { type: "post", perPage: min(20, max(1, val(arguments.attrs.count ?: 3))) };
        if (len(arguments.attrs.category ?: "")) {
            var t = getTerm("category", arguments.attrs.category);
            if (isNull(local.t)) return "";
            opts.termId = t.id;
        }
        var html = '<ul class="dp-post-list">';
        for (var p in listPosts(opts).items)
            html &= '<li><a href="#variables.app.util.attr(variables.app.router.postUrl(p))#">#variables.app.util.e(p.title)#</a></li>';
        return html & '</ul>';
    }

}
