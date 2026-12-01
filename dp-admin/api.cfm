<cfinclude template="_boot.cfm">
<cfsetting requesttimeout="600" showdebugoutput="false">
<cfscript>
// JSON for the administration's scripts. POST requests carry the CSRF token in X-DP-CSRF (checked in _boot.cfm).
action = url.action ?: "";
out = {};
status = 200;
body = {};
if (cgi.request_method == "POST" && findNoCase("application/json", cgi.content_type)) {
    raw = toString(getHttpRequestData().content);
    body = app.util.fromJson(raw, {});
    if (!isStruct(body)) body = {};
}

function mediaJson(required struct m) {
    return {
        id: m.id, title: m.title, alt: m.alt, caption: m.caption, description: m.description, tags: app.media.tagsOf(m),
        mime: m.mime, format: m.format, width: m.width, height: m.height, bytes: m.bytes, sourceBytes: m.source_bytes,
        thumb: app.media.fileUrl(m, 320), url: app.media.fileUrl(m), shareUrl: app.media.shareUrl(m), describedBy: m.described_by,
        originalName: m.original_name, created: ui.when(m.created_at), name: listLast(m.file, "/"), stem: app.media.stemOf(m),
        variants: isStruct(m.variants) ? arrayLen(m.variants.webp ?: []) + (structKeyExists(m.variants, "fallback") ? 1 : 0) : 1
    };
}

try {
    switch (action) {
        case "media.list":
            ui.require("media");
            // perPage: the grids ask for five rows of what fits across them (scrollGrid in admin.js).
            r = app.media.list({ page: val(url.page ?: 1), perPage: min(200, max(1, val(url.perPage ?: 48))), search: url.q ?: "", tag: url.tag ?: "", imagesOnly: (url.images ?: "") == "1", unused: (url.unused ?: "") == "1" });
            out = { items: arrayMap(r.items, function(m) { return mediaJson(m); }), total: r.total, pages: r.pages };
            break;
        case "media.uses":
            // How many places use each item (the library's counters, fetched after the grid shows).
            ui.require("media");
            ids = [];
            for (n in listToArray(url.ids ?: "")) if (val(n) > 0 && arrayLen(ids) < 200) arrayAppend(ids, int(val(n)));
            out = { counts: app.media.usageCounts(ids) };
            break;
        case "media.usage":
            ui.require("media");
            out = app.media.usage(val(url.id ?: 0));
            break;
        case "media.swap":
            // Another image everywhere one page shows this one.
            ui.require("media");
            ui.require("posts");
            out = app.media.swapInPost(val(body.postId ?: 0), val(body.from ?: 0), val(body.to ?: 0));
            break;
        case "media.rename":
            ui.require("media");
            res = app.media.rename(val(body.id ?: 0), left(trim(body.name ?: ""), 120));
            out = { item: mediaJson(app.media.get(val(body.id ?: 0))), changed: res.changed, stem: res.stem, files: res.files, posts: res.posts };
            break;
        case "media.upload":
            ui.require("media");
            // Optional, from the upload dialog: the file name to use (made unique) and an image to copy the details from.
            results = app.media.receiveUploads(me.id, { name: left(trim(form.fileName ?: ""), 120), metaFrom: val(form.metaFrom ?: 0) });
            items = [];
            for (res in results) {
                if (structKeyExists(res, "id")) arrayAppend(items, mediaJson(app.media.get(res.id)));
                else arrayAppend(items, { error: res.error, name: res.name });
            }
            out = { items: items };
            break;
        case "media.update":
            ui.require("media");
            app.media.update(val(body.id ?: 0), body);
            out = mediaJson(app.media.get(val(body.id ?: 0)));
            break;
        case "media.describe":
            ui.require("media");
            out = mediaJson(app.ai.describeMedia(val(body.id ?: 0)));
            break;
        case "media.delete":
            ui.require("media");
            app.media.delete(val(body.id ?: 0));
            out = { ok: true };
            break;
        case "seo.analyze":
            ui.require("posts");
            out = { checks: app.seo.analyze(body), reading: app.readability.measure(body.content ?: "") };
            break;
        case "post.analyze":
            ui.require("posts");
            out = app.ai.analyzePost(val(body.id ?: 0));
            break;
        case "slug":
            out = { slug: app.content.uniqueSlug(app.util.slugify(body.text ?: ""), val(body.id ?: 0), body.type ?: "post") };
            break;
        case "ai.test":
            ui.require("settings");
            out = app.llm.test();
            break;
        case "ai.models":
            // The Claude models a key can use (Settings, AI): with body.key, a key typed but not saved yet.
            ui.require("settings");
            out = { models: app.llm.fetchAnthropicModels(trim(body.key ?: "")) };
            break;
        case "mail.test":
            ui.require("settings");
            if (!len(me.email)) throw(type = "DotCFPress.Invalid", message = "Your profile has no email address to send the test to. Add one in Your profile.");
            err = app.mailer.send(me.email, "Test mail from " & app.options.get("site.title"), "<p>Mail from DotCFPress works.</p>");
            out = { ok: !len(err), message: len(err) ? err : "Sent to " & me.email & "." };
            break;
        case "pages":
            ui.require("posts");
            out = { items: arrayMap(app.content.listPosts({ type: "any", perPage: 200, order: "p.type, p.title" }).items, function(p) { return { id: p.id, title: p.title, type: p.type, url: app.router.postPath(p) }; }) };
            break;
        case "blocks.render":
            // The HTML a layout saves as (the page builder going back to the classic editor).
            ui.require("posts");
            out = { html: app.blocks.toHtml(body.blocks ?: "") };
            break;
        case "builder.templates":
            ui.require("posts");
            out = { items: app.options.get("builder.templates", []) };
            break;
        case "builder.templates.save":
            ui.require("posts");
            name = left(trim(body.name ?: ""), 80);
            if (!len(name) || !isArray(body.sections ?: "") || !arrayLen(body.sections)) throw(type = "DotCFPress.Invalid", message = "Give the saved section a name.");
            saved = app.options.get("builder.templates", []);
            arrayAppend(saved, { id: lCase(left(replace(createUUID(), "-", "", "all"), 12)), name: name, sections: body.sections, by: me.id, created: app.util.dbDate() });
            app.options.set("builder.templates", saved);
            out = { items: saved };
            break;
        case "builder.templates.delete":
            ui.require("posts");
            gone = body.id ?: "";
            saved = arrayFilter(app.options.get("builder.templates", []), function(t) { return (t.id ?: "") != gone; });
            app.options.set("builder.templates", saved);
            out = { items: saved };
            break;
        // Import from WordPress (import.cfm): read the dump, then images in batches, then the rest.
        case "import.inspect":
        case "import.media":
        case "import.content":
            ui.require("settings");
            wp = new core.WpImport(app);
            paths = { dump: trim(body.dump ?: ""), wpContent: trim(body.wpContent ?: ""), prefix: trim(body.prefix ?: "") };
            app.options.set("import.wordpressPaths", paths);
            data = wp.load(paths);
            if (action == "import.inspect") {
                out = wp.summary(data);
                out.mediaToImport = arrayLen(wp.mediaQueue(data, body));
                out.mediaImported = structCount(app.options.get("import.wordpress", {}).media ?: {});
            } else if (action == "import.media") {
                queue = wp.mediaQueue(data, body);
                batch = arrayLen(queue) ? arraySlice(queue, 1, min(arrayLen(queue), max(1, min(20, val(body.count ?: 6))))) : [];
                added = arrayLen(batch) ? wp.importMedia(data, batch, me.id) : 0;
                out = { done: added, processed: arrayLen(batch), remaining: arrayLen(queue) - arrayLen(batch), warnings: wp.importReport().warnings };
            } else {
                out = wp.importContent(data, body, me.id);
            }
            break;
        case "media.seo.scan":
            // Image SEO: which images need it (a description under minWords, or no alt text).
            ui.require("media");
            minWords = max(1, val(body.minWords ?: 12));
            ids = [];
            for (r in app.db.rows("SELECT id, alt, description FROM {media} WHERE mime LIKE 'image/%' ORDER BY id")) {
                if (app.util.wordCount(r.description ?: "") < minWords || !len(trim(r.alt))) arrayAppend(ids, r.id);
            }
            app.options.set("media.seo", { minWords: minWords, workers: min(3, max(1, val(body.workers ?: 2))), embed: (body.embed ?: true) == true });
            out = { ids: ids, total: val(app.db.scalar("SELECT COUNT(*) FROM {media} WHERE mime LIKE 'image/%'", {}, 0)), aiReady: app.llm.isConfigured() };
            break;
        case "media.seo.run":
            ui.require("media");
            if (!app.llm.isConfigured()) throw(type = "DotCFPress.Invalid", message = "Connect an AI model first (Settings, AI)");
            res = app.ai.optimizeImage(val(body.id ?: 0), { minWords: val(body.minWords ?: 12), embed: (body.embed ?: true) == true });
            m = app.media.get(res.id);
            out = { id: res.id, filled: res.filled, tags: res.tags, embedded: res.embedded, title: m.title, alt: m.alt, thumb: app.media.fileUrl(m, 320) };
            break;
        case "import.forget":
            ui.require("settings");
            new core.WpImport(app).forget();
            out = { ok: true };
            break;
        default:
            status = 404;
            out = { error: "Unknown action" };
    }
} catch (any e) {
    status = e.type contains "Invalid" || e.type contains "NotWritable" ? 400 : (e.type contains "AI" ? 502 : 500);
    out = { error: e.message & (len(e.detail ?: "") && status != 500 ? " " & e.detail : "") };
    if (status == 500) cflog(file = "dotcfpress", type = "error", text = "Admin API #action#: #e.message# #e.detail ?: ''#");
}
cfheader(statuscode = status);
cfcontent(type = "application/json; charset=utf-8", reset = true);
writeOutput(serializeJSON(out));
</cfscript>
