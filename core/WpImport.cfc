/**
 * Moves a WordPress site into DotCFPress from a database dump (.sql) and its wp-content folder: images, categories and
 * tags, posts, pages, custom content (portfolio projects and testimonials of Qode/Edge themes), page builder layouts
 * (WPBakery, through WpBakery.cfc), Slider Revolution sliders, Contact Form 7 forms, the menu, SEO titles and
 * descriptions (Yoast and others), old addresses (as redirects), and the site's settings.
 *
 * It can run again: what was imported before is updated, not doubled (the WordPress ids are remembered in the option
 * "import.wordpress"). Images are the slow part, so the administration imports them a few at a time (each batch
 * encoded in parallel threads, media.importThreads, 4 by default):
 *
 *   var wp = new core.WpImport(app);
 *   var data = wp.load({ dump: "C:\backup\site.sql", wpContent: "C:\backup\wp-content" });
 *   for (var batch in ...) wp.importMedia(data, wp.mediaQueue(data).slice(1, 10));
 *   var report = wp.importContent(data);
 */
component {

    variables.typeMap = { "post": "post", "page": "page", "portfolio-item": "portfolio", "testimonials": "testimonial" };
    variables.taxMap = { "category": "category", "post_tag": "tag", "portfolio-category": "portfolio-category", "portfolio-tag": "portfolio-tag",
                         "testimonials_category": "testimonial-category" };
    variables.imageExts = "jpg,jpeg,png,webp,gif,pdf";

    public any function init(required any app) {
        variables.app = arguments.app;
        variables.util = arguments.app.util;
        variables.report = { media: 0, terms: 0, posts: 0, pages: 0, portfolio: 0, testimonials: 0, forms: 0, redirects: 0, menus: 0, warnings: [] };
        return this;
    }

    // ---------------------------------------------------------------- reading the dump

    /**
     * The WordPress data of a dump: opts.dump (the .sql file), opts.wpContent (the wp-content folder, for the images),
     * opts.prefix (the table prefix; found when empty). Kept in memory for the next steps of the same import.
     */
    public struct function load(required struct opts) {
        var path = trim(arguments.opts.dump ?: "");
        if (!fileExists(path)) throw(type = "DotCFPress.Invalid", message = "The database file was not found: #path#");
        var content = trim(arguments.opts.wpContent ?: "");
        if (len(content) && directoryExists(content & "/wp-content")) content &= "/wp-content";
        var key = hash(path & "|" & getFileInfo(path).lastModified & "|" & (arguments.opts.prefix ?: ""));
        var cache = application.dotcfpressWpImport ?: {};
        if (structKeyExists(cache, key)) { cache[key].wpContent = content; return cache[key]; }

        var dump = new WpDump(path);
        var prefix = len(trim(arguments.opts.prefix ?: "")) ? trim(arguments.opts.prefix) : dump.prefix();
        var t = dump.tables(["options", "posts", "postmeta", "terms", "term_taxonomy", "term_relationships", "revslider_sliders", "revslider_slides"], prefix,
            function(table, row) {
                if (table == "options") return !reFindNoCase("^_(site_)?transient|^_wpforms_transient|^rs-|^revslider-|^wpb_js_google|^rewrite_rules$|^cron$", row.option_name);
                if (table == "posts") return !listFind("revision,auto-draft,customize_changeset,oembed_cache,wp_navigation,wp_template,wp_template_part,user_request", row.post_type)
                    && row.post_status != "auto-draft";
                return true;
            });
        var data = { dump: path, prefix: prefix, wpContent: content, options: [:], posts: [:], meta: [:], oldSlugs: [:], terms: [:], tt: [:], rel: [:],
                     sliders: t.revslider_sliders, slides: t.revslider_slides };
        for (var o in t.options) data.options[o.option_name] = o.option_value ?: "";
        for (var p in t.posts) data.posts[p.ID] = p;
        for (var m in t.postmeta) {
            var pid = m.post_id;
            if (!structKeyExists(data.posts, pid)) continue;
            if (!structKeyExists(data.meta, pid)) data.meta[pid] = [:];
            data.meta[pid][m.meta_key] = m.meta_value ?: "";
            if (m.meta_key == "_wp_old_slug") {
                if (!structKeyExists(data.oldSlugs, pid)) data.oldSlugs[pid] = [];
                arrayAppend(data.oldSlugs[pid], m.meta_value);
            }
        }
        for (var tm in t.terms) data.terms[tm.term_id] = tm;
        for (var x in t.term_taxonomy) data.tt[x.term_taxonomy_id] = x;
        for (var r in t.term_relationships) {
            if (!structKeyExists(data.rel, r.object_id)) data.rel[r.object_id] = [];
            arrayAppend(data.rel[r.object_id], r.term_taxonomy_id);
        }
        data.siteUrl = reReplace(data.options.home ?: (data.options.siteurl ?: ""), "/+$", "");
        data.host = reReplace(reReplace(data.siteUrl, "^https?://", ""), "^www\.", "");
        // Attachments by file: "2019/09/logo.webp" → id.
        data.files = [:];
        for (var id in data.posts) {
            var a = data.posts[id];
            if (a.post_type != "attachment") continue;
            var f = (data.meta[id] ?: {})._wp_attached_file ?: "";
            if (len(f)) data.files[lCase(f)] = id;
        }
        cache = {};
        cache[key] = data;
        application.dotcfpressWpImport = cache;
        return data;
    }

    /** What the dump holds, for the administration to show before importing. */
    public struct function summary(required struct data) {
        var counts = [:];
        for (var id in arguments.data.posts) {
            var p = arguments.data.posts[id];
            var k = p.post_type & (p.post_status == "publish" || p.post_type == "attachment" ? "" : " (" & p.post_status & ")");
            counts[k] = (counts[k] ?: 0) + 1;
        }
        var active = unserialize(arguments.data.options.active_plugins ?: "");
        var plugins = isArray(active) ? arrayMap(active, function(x) { return listFirst(x, "/"); }) : [];
        return { prefix: arguments.data.prefix, site: arguments.data.siteUrl, title: decode(arguments.data.options.blogname ?: ""),
                 theme: arguments.data.options.template ?: "", counts: counts, sliders: arrayLen(arguments.data.sliders), plugins: plugins };
    }

    // ---------------------------------------------------------------- images

    /** The attachment ids still to import: those the content uses (or every one, opts.allMedia). */
    public array function mediaQueue(required struct data, struct opts = {}) {
        var state = stateOf();
        var wanted = [:];
        var d = arguments.data;
        if ((arguments.opts.allMedia ?: false) == true) {
            for (var id in d.posts) if (d.posts[id].post_type == "attachment") wanted[id] = true;
        } else {
            for (var id2 in d.posts) {
                var p = d.posts[id2];
                if (!structKeyExists(variables.typeMap, p.post_type) || !importable(p)) continue;
                var m = d.meta[id2] ?: {};
                if (val(m._thumbnail_id ?: 0)) wanted[m._thumbnail_id] = true;
                for (var g in listToArray(m["edgt_portfolio-image-gallery"] ?: "")) wanted[trim(g)] = true;
                if (formatOf(d, id2) == "gallery") for (var g2 in listToArray(m.edgtf_post_gallery_images_meta ?: "")) wanted[trim(g2)] = true;
                referencedIn(d, p.post_content ?: "", wanted);
            }
            for (var sl in d.slides) referencedIn(d, (sl.params ?: "") & (sl.layers ?: ""), wanted);
            // The logo, the icon and what the widgets show.
            var themeOpts = unserialize(d.options["edgt_options_" & (d.options.template ?: "")] ?: "");
            if (isStruct(themeOpts)) for (var k in ["logo_image", "logo_image_mobile", "logo_image_sticky"]) referencedIn(d, themeOpts[k] ?: "", wanted);
            if (val(d.options.site_icon ?: 0)) wanted[d.options.site_icon] = true;
            referencedIn(d, (d.options.widget_custom_html ?: "") & (d.options.widget_text ?: "") & (d.options.widget_media_image ?: ""), wanted);
        }
        var out = [];
        for (var w in wanted) {
            var a = d.posts[w] ?: {};
            if (structIsEmpty(a) || a.post_type != "attachment" || structKeyExists(state.media, w)) continue;
            arrayAppend(out, val(w));
        }
        arraySort(out, "numeric");
        return out;
    }

    /** Attachment ids an HTML or shortcode text points at (by id or by file address). */
    private void function referencedIn(required struct data, required string text, required struct wanted) {
        var s = arguments.text;
        if (!len(s)) return;
        for (var re in ["wp-image-([0-9]+)", "\bimage=""([0-9]+)""", "\bbackground_image=""([0-9]+)""", "\bparallax_background_image=""([0-9]+)""",
                        "[?&]id=([0-9]+)", """imageId"":""?([0-9]+)", "\bids=""([0-9,\s]+)""", "\bimages=""([0-9,\s]+)"""]) {
            for (var hit in reMatchNoCase(re, s)) {
                for (var n in listToArray(reReplace(hit, "[^0-9,]", "", "all"))) if (val(n)) arguments.wanted[val(n)] = true;
            }
        }
        for (var u in reMatchNoCase("wp-content(\\?/)uploads(\\?/)[^""'\s)<>\]]+\.(jpe?g|png|webp|gif|pdf)", s)) {
            var id = attachmentByUrl(arguments.data, replace(u, "\/", "/", "all"));
            if (id) arguments.wanted[id] = true;
        }
    }

    /** The attachment a file address is (or is a resized copy of): 0 when none. */
    private numeric function attachmentByUrl(required struct data, required string url) {
        var f = lCase(reReplaceNoCase(arguments.url, "^.*?wp-content/uploads/", ""));
        f = reReplace(f, "[?##].*$", "");
        if (structKeyExists(arguments.data.files, f)) return val(arguments.data.files[f]);
        // name-1024x683.jpg, name-scaled.jpg, and the WebP copies some plugins make (name.jpg.webp).
        var base = reReplace(reReplace(f, "\.(jpe?g|png|gif)\.webp$", ".\1"), "-([0-9]+x[0-9]+|scaled|e[0-9]{10,})(\.[a-z0-9]+)$", "\2");
        if (structKeyExists(arguments.data.files, base)) return val(arguments.data.files[base]);
        var stem = reReplace(base, "\.[a-z0-9]+$", "");
        for (var ext in ["jpg", "jpeg", "png", "webp", "gif"]) {
            if (structKeyExists(arguments.data.files, stem & "." & ext)) return val(arguments.data.files[stem & "." & ext]);
            if (structKeyExists(arguments.data.files, stem & "-scaled." & ext)) return val(arguments.data.files[stem & "-scaled." & ext]);
        }
        return 0;
    }

    /** Imports the given attachments into the media library; returns how many were added. */
    public numeric function importMedia(required struct data, required array ids, numeric userId = 0) {
        var state = stateOf();
        var done = 0;
        setting requestTimeout = 3600;
        // First what each image needs (and what can't come over); then the encoding, several images at a time.
        var jobs = [];
        for (var id in arguments.ids) {
            if (structKeyExists(state.media, id)) continue;
            var a = arguments.data.posts[id] ?: {};
            var m = arguments.data.meta[id] ?: {};
            var file = m._wp_attached_file ?: "";
            if (structIsEmpty(a) || !len(file)) { state.media[id] = 0; continue; }
            var src = arguments.data.wpContent & "/uploads/" & file;
            // WordPress keeps the original beside a "-scaled" copy; the original is better when it is not too large.
            var original = len(m._wp_attachment_metadata ?: "") ? (unserialize(m._wp_attachment_metadata).original_image ?: "") : "";
            if (len(original) && fileExists(getDirectoryFromPath(src) & original) && getFileInfo(getDirectoryFromPath(src) & original).size < 30 * 1024 * 1024) src = getDirectoryFromPath(src) & original;
            if (!fileExists(src)) { warn("Image #id# (#file#) is not in the wp-content folder"); state.media[id] = 0; continue; }
            var ext = lCase(listLast(src, "."));
            if (!listFind(variables.imageExts, ext)) { warn("#file#: only images and PDFs are imported"); state.media[id] = 0; continue; }
            arrayAppend(jobs, { id: id, file: file, src: src, name: listLast(src, "/\"), opts: {
                date: a.post_date, title: decode(a.post_title), alt: m._wp_attachment_image_alt ?: "", caption: decode(a.post_excerpt ?: ""),
                description: variables.util.stripHtml(a.post_content ?: ""), describe: false, maxMb: 100 } });
        }
        var results = encodeAll(jobs, arguments.userId);
        // The library rows: one commit for the batch.
        var media = variables.app.media;
        done = variables.app.db.atomic(function() {
            var added = 0;
            for (var i = 1; i <= arrayLen(jobs); i++) {
                var r = results[i];
                if (structKeyExists(r, "row")) {
                    try {
                        state.media[jobs[i].id] = media.storeFile(r.row, jobs[i].opts);
                        added++;
                        continue;
                    } catch (any e) {
                        r.error = e.message;
                    }
                }
                warn("#jobs[i].file#: #r.error ?: 'not imported'#");
                state.media[jobs[i].id] = 0;
            }
            return added;
        });
        saveState(state);
        variables.report.media += done;
        return done;
    }

    /**
     * Encodes the images of jobs into the uploads folder, in parallel: WebP at several widths takes most of a second an
     * image on one core, so a few threads (media.importThreads, 4 by default) each take every n-th image. Returns,
     * in the order of jobs, {row} (for Media.storeFile) or {error}.
     */
    private array function encodeAll(required array jobs, numeric userId = 0) {
        var count = arrayLen(arguments.jobs);
        var out = [];
        if (!count) return out;
        var workers = max(1, min(count, min(8, val(variables.app.options.get("media.importThreads", 4)))));
        var names = [];
        var tag = left(replace(createUUID(), "-", "", "all"), 10);
        for (var w = 1; w <= workers; w++) {
            var mine = [];
            for (var i = w; i <= count; i += workers) arrayAppend(mine, { index: i, job: arguments.jobs[i] });
            var name = "dpImport#tag#_#w#";
            arrayAppend(names, name);
            thread name = name action = "run" work = mine userId = arguments.userId {
                thread.results = [];
                for (var item in attributes.work) {
                    try {
                        arrayAppend(thread.results, { index: item.index, row: variables.app.media.prepareFile(item.job.src, item.job.name, attributes.userId, item.job.opts) });
                    } catch (any e) {
                        arrayAppend(thread.results, { index: item.index, error: e.message });
                    }
                }
            }
        }
        thread action = "join" name = arrayToList(names) timeout = 3000000;
        for (var k = 1; k <= count; k++) arrayAppend(out, { error: "the image was not encoded in time" });
        for (var n in names) {
            var t = cfthread[n];
            if (!isArray(t.results ?: "")) continue;
            for (var res in t.results) out[res.index] = res;
        }
        return out;
    }

    // ---------------------------------------------------------------- everything else

    /** Terms, forms, posts, pages, projects, testimonials, menus, redirects and settings; returns the report. */
    public struct function importContent(required struct data, struct opts = {}, numeric userId = 0) {
        setting requestTimeout = 3600;
        var d = arguments.data;
        var state = stateOf();
        variables.d = d;
        variables.state = state;
        var db = variables.app.db;
        // Each step (and each post with its categories, tags and redirects) is one commit, not one per row.
        db.atomic(function() { importTerms(d, state); importForms(d, state); });
        var bakery = new WpBakery(context(d, state));
        variables.bakery = bakery;

        // Posts first without parents (any order), then parents, so every parent exists.
        var ids = [];
        for (var id in d.posts) if (structKeyExists(variables.typeMap, d.posts[id].post_type) && importable(d.posts[id], arguments.opts)) arrayAppend(ids, val(id));
        arraySort(ids, "numeric");
        var userId = arguments.userId;
        for (var pid in ids) {
            try { db.atomic(function() { importPost(d, state, pid, userId); }); }
            catch (any e) {
                warn("#d.posts[pid].post_type# #pid# (#decode(d.posts[pid].post_title)#): #e.message#");
                // Rolled back: forget an id that was given to it in the meantime.
                if (structKeyExists(state.posts, pid) && isNull(variables.app.content.getPost(state.posts[pid]))) structDelete(state.posts, pid);
            }
        }
        db.atomic(function() {
            for (var pid2 in ids) {
                var parent = val(d.posts[pid2].post_parent ?: 0);
                if (parent && structKeyExists(state.posts, parent) && structKeyExists(state.posts, pid2))
                    db.update("posts", state.posts[pid2], { parent_id: state.posts[parent] });
            }
            // Links between posts made before the target existed (a project's "back to" page).
            for (var pid3 in ids) fixBackLink(d, state, pid3);
        });
        db.atomic(function() { importRedirects(d, state); });
        db.atomic(function() { importMenus(d, state); });
        if ((arguments.opts.settings ?: true) == true) importSettings(d, state, arguments.userId);
        for (var w in bakery.warnings()) warn(w);
        saveState(state);
        // The database's statistics, for the new size of its tables.
        db.optimize();
        return variables.report;
    }

    /** What happened so far: counts and warnings. */
    public struct function importReport() { return variables.report; }

    /** Both steps in one go (for scripts: dotcf run). */
    public struct function run(required struct opts, numeric userId = 0) {
        var data = load(arguments.opts);
        importMedia(data, mediaQueue(data, arguments.opts), arguments.userId);
        return importContent(data, arguments.opts, arguments.userId);
    }

    private boolean function importable(required struct p, struct opts = {}) {
        if (listFind("publish,future,private", arguments.p.post_status)) return true;
        return arguments.p.post_status == "draft" && (arguments.opts.drafts ?: true) == true;
    }

    // ---------------------------------------------------------------- terms

    private void function importTerms(required struct d, required struct state) {
        // Every term with posts, and the parents of those.
        var keep = [:];
        for (var tt in arguments.d.tt) {
            var x = arguments.d.tt[tt];
            if (!structKeyExists(variables.taxMap, x.taxonomy) || val(x.count) <= 0) continue;
            var cur = x;
            while (!isNull(local.cur) && !structKeyExists(keep, cur.term_taxonomy_id)) {
                keep[cur.term_taxonomy_id] = true;
                cur = parentTT(arguments.d, cur);
            }
        }
        // Parents before children.
        var pending = structKeyArray(keep);
        var guard = 0;
        while (arrayLen(pending) && guard++ < 20) {
            var next = [];
            for (var k in pending) {
                var x2 = arguments.d.tt[k];
                var p = parentTT(arguments.d, x2);
                if (!isNull(local.p) && !structKeyExists(arguments.state.terms, p.term_taxonomy_id)) { arrayAppend(next, k); continue; }
                var term = arguments.d.terms[x2.term_id];
                var id = variables.app.content.saveTerm({ id: arguments.state.terms[k] ?: 0, taxonomy: variables.taxMap[x2.taxonomy], name: decode(term.name),
                    slug: term.slug, description: x2.description ?: "", parent_id: isNull(local.p) ? 0 : arguments.state.terms[p.term_taxonomy_id] });
                arguments.state.terms[k] = id;
                variables.report.terms++;
            }
            pending = next;
        }
    }

    private any function parentTT(required struct d, required struct x) {
        if (!val(arguments.x.parent)) return javacast("null", "");
        for (var k in arguments.d.tt) {
            var y = arguments.d.tt[k];
            if (y.term_id == arguments.x.parent && y.taxonomy == arguments.x.taxonomy) return y;
        }
        return javacast("null", "");
    }

    /** The new slug of a term, from its WordPress slug or name ("" when it wasn't imported). */
    private string function termSlug(required string taxonomy, required string value) {
        var v = lCase(trim(decode(arguments.value)));
        for (var k in variables.state.terms) {
            var x = variables.d.tt[k] ?: {};
            if (structIsEmpty(x) || (variables.taxMap[x.taxonomy] ?: "") != arguments.taxonomy) continue;
            var t = variables.d.terms[x.term_id];
            if (lCase(t.slug) == v || lCase(decode(t.name)) == v) {
                var mine = variables.app.content.getTermById(variables.state.terms[k]);
                return isNull(local.mine) ? "" : mine.slug;
            }
        }
        return "";
    }

    // ---------------------------------------------------------------- forms

    private void function importForms(required struct d, required struct state) {
        for (var id in arguments.d.posts) {
            var p = arguments.d.posts[id];
            if (p.post_type != "wpcf7_contact_form") continue;
            var m = arguments.d.meta[id] ?: {};
            var src = len(m._form ?: "") ? m._form : p.post_content;
            var fields = [];
            var submit = "Send";
            // <label> Your Name (required) [text* your-name] </label>, or a tag on its own.
            var pos = 1;
            while (true) {
                var hit = reFind("\[(text|email|tel|url|number|date|textarea|select|checkbox|radio|acceptance|submit)(\*?)(\s[^\]]*)?\]", src, pos, true);
                if (hit.pos[1] == 0) break;
                var kind = mid(src, hit.pos[2], hit.len[2]);
                var required = hit.len[3] > 0;
                var rest = hit.len[4] > 0 ? trim(mid(src, hit.pos[4], hit.len[4])) : "";
                // The label: the text since the previous tag or <label>.
                var before = mid(src, pos, hit.pos[1] - pos);
                var label = trim(variables.util.stripHtml(listLast(reReplace(before, "</?label[^>]*>", chr(1), "all"), chr(1))));
                label = trim(reReplaceNoCase(label, "\(required\)", ""));
                pos = hit.pos[1] + hit.len[1];
                if (kind == "submit") { var q = reMatch("""([^""]*)""", rest); if (arrayLen(q)) submit = replace(q[1], """", "", "all"); continue; }
                var name = listFirst(rest, " ");
                var options = arrayMap(reMatch("""([^""]*)""", rest), function(x) { return replace(x, """", "", "all"); });
                var type = kind == "acceptance" ? "checkbox" : (kind == "checkbox" ? "checkboxes" : kind);
                if (type == "text" && reFindNoCase("phone|number|tel", label)) type = "tel";
                arrayAppend(fields, { name: replace(name, "-", "_", "all"), label: len(label) ? label : name, type: type, required: required,
                    options: kind == "select" || kind == "radio" || kind == "checkbox" ? options : [] });
            }
            var mail = unserialize(m._mail ?: "");
            var messages = unserialize(m._messages ?: "");
            var settings = { submitLabel: submit, store: true, honeypot: true };
            if (isStruct(mail) && (mail.active ?: true) && len(mail.recipient ?: "") && !find("[", mail.recipient)) settings.notify = mail.recipient;
            if (isStruct(messages) && len(messages.mail_sent_ok ?: "")) settings.successMessage = messages.mail_sent_ok;
            var mail2 = unserialize(m._mail_2 ?: "");
            if (isStruct(mail2) && (mail2.active ?: false) == true) settings.confirmEmail = true;
            var title = decode(p.post_title);
            var existing = structKeyExists(arguments.state.forms, id) ? variables.app.forms.get(arguments.state.forms[id]) : javacast("null", "");
            var newId = variables.app.forms.save({ id: isNull(local.existing) ? 0 : existing.id, title: title, slug: isNull(local.existing) ? title : existing.slug,
                fields: serializeJSON(fields), settings: serializeJSON(settings) });
            arguments.state.forms[id] = variables.app.forms.get(newId).slug;
            variables.report.forms++;
        }
    }

    // ---------------------------------------------------------------- posts

    private void function importPost(required struct d, required struct state, required numeric wpId, required numeric userId) {
        var p = arguments.d.posts[arguments.wpId];
        var m = arguments.d.meta[arguments.wpId] ?: {};
        var type = variables.typeMap[p.post_type];
        var input = { id: arguments.state.posts[arguments.wpId] ?: 0, type: type, status: p.post_status == "publish" || p.post_status == "future" ? "published" : "draft",
                      title: decode(p.post_title), slug: len(p.post_name) ? urlDecode(p.post_name) : "", excerpt: decode(p.post_excerpt ?: ""), menu_order: val(p.menu_order),
                      published_at: p.post_date, author_id: arguments.userId, featured_media_id: mediaId(val(m._thumbnail_id ?: 0)) };
        // A post that no longer exists keeps nothing of it.
        if (input.id && isNull(variables.app.content.getPost(input.id))) input.id = 0;
        var meta = input.id ? variables.app.content.meta(variables.app.content.getPost(input.id)) : {};
        meta.wpId = arguments.wpId;
        var content = p.post_content ?: "";

        switch (type) {
            case "testimonial":
                input.title = len(trim(m.edgtf_testimonial_author ?: "")) ? trim(m.edgtf_testimonial_author) : input.title;
                content = len(trim(m.edgtf_testimonial_text ?: "")) ? "<p>" & variables.util.e(trim(m.edgtf_testimonial_text)) & "</p>" : content;
                if (len(m.edgtf_testimonial_job ?: "")) meta.role = m.edgtf_testimonial_job;
                if (len(m.edgtf_testimonial_title ?: "")) meta.headline = m.edgtf_testimonial_title;
                break;
            case "portfolio":
                var gallery = [];
                for (var g in listToArray(m["edgt_portfolio-image-gallery"] ?: "")) { var gid = mediaId(val(g)); if (gid) arrayAppend(gallery, gid); }
                meta.gallery = gallery;
                var fields = [];
                var raw = unserialize(m.edgt_portfolios ?: "");
                if (isArray(raw)) {
                    arraySort(raw, function(a, b) { return val(a.optionlabelordernumber ?: 0) - val(b.optionlabelordernumber ?: 0); });
                    for (var f in raw) if (isStruct(f) && len(trim(f.optionLabel ?: "")))
                        arrayAppend(fields, { label: decode(f.optionLabel), value: decode(f.optionValue ?: ""), url: linkOf(f.optionUrl ?: "") });
                }
                meta.fields = fields;
                var layouts = { "small-images": "small-images", "small-slider": "small-slider", "big-images": "big-images", "big-slider": "big-slider",
                    "gallery": "gallery", "small-masonry": "gallery", "big-masonry": "gallery", "masonry": "gallery", "split-screen": "split", "split": "split",
                    "full-screen-slider": "fullscreen", "full-width-slider": "big-slider", "full-width-custom": "custom", "custom": "custom" };
                var lay = m.edgtf_portfolio_single_template_meta ?: "";
                if (structKeyExists(layouts, lay)) meta.layout = layouts[lay];
                break;
            case "post":
                var fmt = formatOf(arguments.d, arguments.wpId);
                if (fmt != "standard") meta.format = fmt; else structDelete(meta, "format");
                if (fmt == "quote") {
                    meta.quoteAuthor = input.title;
                    if (len(trim(m.edgtf_post_quote_text_meta ?: ""))) input.excerpt = trim(m.edgtf_post_quote_text_meta);
                }
                if (fmt == "link" && len(m.edgtf_post_link_link_meta ?: "")) meta.linkUrl = m.edgtf_post_link_link_meta;
                if (listFind("video,audio", fmt)) meta.videoUrl = m.edgtf_post_video_link_meta ?: (m.edgtf_post_audio_link_meta ?: "");
                if (fmt == "gallery") {
                    var pg = [];
                    for (var g2 in listToArray(m.edgtf_post_gallery_images_meta ?: "")) { var gid2 = mediaId(val(g2)); if (gid2) arrayAppend(pg, gid2); }
                    meta.gallery = pg;
                }
                break;
            case "page":
                input.template = pageTemplate(arguments.d, m);
                break;
        }

        // The layout: WPBakery pages become builder layouts; a post's single text block stays plain text.
        if (variables.bakery.isBakery(content)) {
            var doc = variables.bakery.convert(content);
            var flat = flatten(doc);
            if (len(flat) && type != "page") { input.content = flat; input.blocks = ""; }
            else input.blocks = serializeJSON(doc);
        } else {
            input.content = rewriteHtml(variables.bakery.autop(expandShortcodes(content)));
            input.blocks = "";
        }

        // Articles from the GrandRanker feed: what the plugin needs to know them again, and their structured data.
        if (len(m._grandranker_guid ?: "")) {
            var schema = unserialize(m._grandranker_schema ?: "");
            meta.grandranker = { guid: m._grandranker_guid, hash: m._grandranker_hash ?: "", source: m._grandranker_source ?: "",
                                 schema: isArray(schema) ? schema : (len(m._grandranker_schema ?: "") && isJSON(m._grandranker_schema) ? [m._grandranker_schema] : []) };
        }

        // SEO from Yoast, Easy WP Meta Description or Add Meta Tags.
        // Only the plugins the site runs: fields an old, switched-off SEO plugin left behind are not what visitors see.
        var seoOn = seoPlugins(arguments.d);
        var desc = "";
        var seoTitle = "";
        if (seoOn.yoast) { desc = m._yoast_wpseo_metadesc ?: ""; seoTitle = m._yoast_wpseo_title ?: ""; }
        if (!len(trim(desc)) && seoOn.easy) desc = m._easy_wp_meta_description ?: "";
        if (seoOn.amt) { if (!len(trim(desc))) desc = m._amt_description ?: ""; if (!len(trim(seoTitle))) seoTitle = m._amt_title ?: ""; }
        input.seo_description = len(trim(desc)) ? left(decode(trim(desc)), 500) : "";
        input.seo_title = len(trim(seoTitle)) && !find("%%", seoTitle) ? left(decode(trim(seoTitle)), 300) : "";
        if (len(m._yoast_wpseo_focuskw ?: "")) input.focus_keyword = left(m._yoast_wpseo_focuskw, 191);
        if (len(m._yoast_wpseo_canonical ?: "")) input.canonical = m._yoast_wpseo_canonical;
        if ((m["_yoast_wpseo_meta-robots-noindex"] ?: "") == "1") input.noindex = 1;

        // Categories and tags of any taxonomy.
        var terms = [:];
        for (var tt in arguments.d.rel[arguments.wpId] ?: []) {
            var x = arguments.d.tt[tt] ?: {};
            if (structIsEmpty(x) || !structKeyExists(variables.taxMap, x.taxonomy) || !structKeyExists(arguments.state.terms, tt)) continue;
            var tax = variables.taxMap[x.taxonomy];
            if (!structKeyExists(terms, tax)) terms[tax] = [];
            arrayAppend(terms[tax], arguments.state.terms[tt]);
        }
        input.terms = terms;
        if (structKeyExists(terms, "category")) input.categories = terms.category;
        if (structKeyExists(terms, "tag")) input.tags = terms.tag;
        input.meta = meta;

        makeRoom(type, input.slug, input.id);
        var newId = variables.app.content.save(input, arguments.userId);
        arguments.state.posts[arguments.wpId] = newId;
        var counter = { post: "posts", page: "pages", portfolio: "portfolio", testimonial: "testimonials" };
        variables.report[counter[type]]++;
    }

    /**
     * The WordPress address wins: something of this site (not imported) already at it, such as the sample page made at
     * setup, moves aside to slug-old as a draft, so links and search results keep pointing where they did.
     */
    private void function makeRoom(required string type, required string slug, required numeric keepId) {
        if (!len(arguments.slug)) return;
        var db = variables.app.db;
        var shared = listFind("post,page", arguments.type) > 0;
        var other = db.row("SELECT id, title, type, meta FROM {posts} WHERE slug = :s AND id <> :id AND " & (shared ? "type IN ('post', 'page')" : "type = :t"),
            { s: arguments.slug, id: { value: arguments.keepId, cfsqltype: "integer" }, t: arguments.type });
        if (isNull(local.other)) return;
        var m = variables.util.fromJson(other.meta, {});
        if (isStruct(m) && structKeyExists(m, "wpId")) return;
        db.update("posts", other.id, { slug: variables.app.content.uniqueSlug(arguments.slug & "-old", other.id, other.type), status: "draft" });
        warn("""#other.title#"" was at /#arguments.slug#/: it is now a draft at /#arguments.slug#-old/");
    }

    /** Which SEO plugins the WordPress site runs (all of them when the list of active plugins can't be read). */
    private struct function seoPlugins(required struct d) {
        if (structKeyExists(variables, "seoOn")) return variables.seoOn;
        var active = unserialize(arguments.d.options.active_plugins ?: "");
        var slugs = isArray(active) ? arrayToList(arrayMap(active, function(x) { return listFirst(x, "/"); })) : "";
        var all = !len(slugs);
        variables.seoOn = { yoast: all || listFind(slugs, "wordpress-seo") > 0, easy: all || listFind(slugs, "easy-wp-meta-description") > 0,
                                   amt: all || listFind(slugs, "add-meta-tags") > 0 };
        return variables.seoOn;
    }

    /** The page template: the title area off (the theme's default or the page's) gives the page builder the whole page. */
    private string function pageTemplate(required struct d, required struct m) {
        var themeOpts = themeOptions(arguments.d);
        var show = arguments.m.edgtf_show_title_area_meta ?: "";
        if (!len(show)) show = themeOpts.show_title_area ?: "yes";
        var active = variables.app.options.get("theme.active", "");
        if (show == "no" && fileExists(variables.app.path("themes/" & active & "/page-canvas.cfm"))) return "page-canvas.cfm";
        if (findNoCase("full-width", arguments.m._wp_page_template ?: "") && fileExists(variables.app.path("themes/" & active & "/page-full.cfm"))) return "page-full.cfm";
        return "";
    }

    /** A layout of one column of text and headings: its HTML (for posts, which read better as plain text). */
    private string function flatten(required struct doc) {
        if (arrayLen(arguments.doc.sections) != 1 || arrayLen(arguments.doc.sections[1].columns) != 1) return "";
        var html = "";
        for (var e in arguments.doc.sections[1].columns[1].elements) {
            if (e.type == "text") html &= e.settings.html & chr(10);
            else if (e.type == "heading") html &= "<h#e.settings.level#>" & e.settings.text & "</h#e.settings.level#>" & chr(10);
            else if (e.type == "spacer") continue;
            else if (e.type == "html" && !find("[", e.settings.code)) html &= e.settings.code & chr(10);
            else return "";
        }
        return trim(html);
    }

    /** A project's "back to" page, once every page exists. */
    private void function fixBackLink(required struct d, required struct state, required numeric wpId) {
        var back = val((arguments.d.meta[arguments.wpId] ?: {}).portfolio_single_back_to_link ?: 0);
        if (!back || !structKeyExists(arguments.state.posts, back) || !structKeyExists(arguments.state.posts, arguments.wpId)) return;
        var p = variables.app.content.getPost(arguments.state.posts[arguments.wpId]);
        if (isNull(local.p)) return;
        var meta = variables.app.content.meta(p);
        if ((meta.backTo ?: 0) == arguments.state.posts[back]) return;
        meta.backTo = arguments.state.posts[back];
        variables.app.db.update("posts", p.id, { meta: serializeJSON(meta) });
    }

    private string function formatOf(required struct d, required any wpId) {
        for (var tt in arguments.d.rel[arguments.wpId] ?: []) {
            var x = arguments.d.tt[tt] ?: {};
            if (!structIsEmpty(x) && x.taxonomy == "post_format") return replace(arguments.d.terms[x.term_id].slug, "post-format-", "");
        }
        return "standard";
    }

    // ---------------------------------------------------------------- old addresses

    private void function importRedirects(required struct d, required struct state) {
        for (var wpId in arguments.d.oldSlugs) {
            if (!structKeyExists(arguments.state.posts, wpId)) continue;
            var p = variables.app.content.getPost(arguments.state.posts[wpId]);
            if (isNull(local.p) || p.status != "published") continue;
            var target = variables.app.router.postPath(p);
            var base = variables.app.types.get(p.type).base;
            for (var old in arguments.d.oldSlugs[wpId]) {
                var from = (len(base) && !listFind("post,page", p.type) ? "/" & base : "") & "/" & urlDecode(old) & "/";
                if (from == target || !len(old)) continue;
                // Not when something else lives at that address now.
                var taken = variables.app.content.getBySlug(urlDecode(old), listFind("post,page", p.type) ? "" : p.type);
                if (!isNull(local.taken)) continue;
                variables.app.content.addRedirect(from, target, 301);
                variables.report.redirects++;
            }
        }
        // Old image addresses (search engines and other sites link to them) go to the library's copies. The images and
        // the redirects already there are read once (the struct stays ours when a write empties the request's cache).
        var mediaIds = [];
        for (var aid0 in arguments.state.media) if (arguments.state.media[aid0]) arrayAppend(mediaIds, arguments.state.media[aid0]);
        variables.app.media.preload(mediaIds);
        var library = variables.app.db.cache("media");
        var existing = {};
        for (var r in variables.app.db.rows("SELECT from_path FROM {redirects} WHERE from_path LIKE '/wp-content/uploads/%'")) existing[r.from_path] = true;
        var now = variables.util.dbDate();
        for (var aid in arguments.state.media) {
            var newMedia = arguments.state.media[aid];
            if (!newMedia) continue;
            var file = (arguments.d.meta[aid] ?: {})._wp_attached_file ?: "";
            if (!len(file) || !isStruct(library[int(newMedia)] ?: "")) continue;
            var oldFile = "/wp-content/uploads/" & file;
            if (structKeyExists(existing, oldFile)) continue;
            variables.app.db.insert("redirects", { from_path: oldFile, to_path: variables.app.media.shareUrl(library[int(newMedia)]), code: 301, hits: 0, created_at: now });
            existing[oldFile] = true;
            variables.report.redirects++;
        }
    }

    // ---------------------------------------------------------------- menus

    private void function importMenus(required struct d, required struct state) {
        var mods = unserialize(arguments.d.options["theme_mods_" & (arguments.d.options.stylesheet ?: "")] ?: "");
        var locations = isStruct(mods) ? (mods.nav_menu_locations ?: {}) : {};
        var primaryTerm = 0;
        for (var loc in ["primary", "main-navigation", "main", "header", "top"]) if (val(locations[loc] ?: 0)) { primaryTerm = val(locations[loc]); break; }
        if (!primaryTerm) for (var l in locations) { primaryTerm = val(locations[l]); break; }
        var footerTerm = 0;
        for (var loc2 in ["footer", "footer-navigation", "footer_menu"]) if (val(locations[loc2] ?: 0)) { footerTerm = val(locations[loc2]); break; }
        if (primaryTerm) { variables.app.options.set("menus.primary", menuTree(arguments.d, arguments.state, primaryTerm)); variables.report.menus++; }
        if (footerTerm && footerTerm != primaryTerm) { variables.app.options.set("menus.footer", menuTree(arguments.d, arguments.state, footerTerm)); variables.report.menus++; }
    }

    private array function menuTree(required struct d, required struct state, required numeric termId) {
        var items = [];
        for (var id in arguments.d.posts) {
            var p = arguments.d.posts[id];
            if (p.post_type != "nav_menu_item" || p.post_status != "publish") continue;
            var inMenu = false;
            for (var tt in arguments.d.rel[id] ?: []) {
                var x = arguments.d.tt[tt] ?: {};
                if (!structIsEmpty(x) && x.term_id == arguments.termId && x.taxonomy == "nav_menu") inMenu = true;
            }
            if (inMenu) arrayAppend(items, p);
        }
        arraySort(items, function(a, b) { return val(a.menu_order) - val(b.menu_order); });
        var nodes = [:];
        var roots = [];
        for (var it in items) {
            var m = arguments.d.meta[it.ID] ?: {};
            var node = { label: decode(it.post_title), children: [] };
            var kind = m._menu_item_type ?: "custom";
            var obj = val(m._menu_item_object_id ?: 0);
            if (kind == "post_type" && structKeyExists(arguments.state.posts, obj)) {
                node.postId = arguments.state.posts[obj];
                if (!len(node.label)) node.label = decode(arguments.d.posts[obj].post_title ?: "");
            } else if (kind == "taxonomy") {
                for (var tt2 in arguments.state.terms) if ((arguments.d.tt[tt2].term_id ?: 0) == obj) node.termId = arguments.state.terms[tt2];
                if (!len(node.label)) node.label = decode(arguments.d.terms[obj].name ?: "");
            } else {
                var u = m._menu_item_url ?: "";
                node.url = u == "##" ? "" : linkOf(u);
            }
            if ((m._menu_item_target ?: "") == "_blank") node.newTab = true;
            nodes[it.ID] = node;
            var parent = val(m._menu_item_menu_item_parent ?: 0);
            if (parent && structKeyExists(nodes, parent)) arrayAppend(nodes[parent].children, node);
            else arrayAppend(roots, node);
        }
        return roots;
    }

    // ---------------------------------------------------------------- settings

    private void function importSettings(required struct d, required struct state, required numeric userId) {
        var o = variables.app.options;
        var site = { title: decode(arguments.d.options.blogname ?: ""), tagline: decode(arguments.d.options.blogdescription ?: "") };
        if ((arguments.d.options.show_on_front ?: "") == "page" && structKeyExists(arguments.state.posts, val(arguments.d.options.page_on_front ?: 0))) {
            site.homepage = "page";
            site.homepagePageId = arguments.state.posts[val(arguments.d.options.page_on_front)];
            if (structKeyExists(arguments.state.posts, val(arguments.d.options.page_for_posts ?: 0))) site.postsPageId = arguments.state.posts[val(arguments.d.options.page_for_posts)];
        }
        if (val(arguments.d.options.posts_per_page ?: 0)) site.postsPerPage = val(arguments.d.options.posts_per_page);
        if (val(arguments.d.options.site_icon ?: 0) && mediaId(val(arguments.d.options.site_icon))) site.iconMediaId = mediaId(val(arguments.d.options.site_icon));
        var themeOpts = themeOptions(arguments.d);
        var logo = byUrl(themeOpts.logo_image ?: "");
        var mods = unserialize(arguments.d.options["theme_mods_" & (arguments.d.options.stylesheet ?: "")] ?: "");
        if (!logo && isStruct(mods) && val(mods.custom_logo ?: 0)) logo = mediaId(val(mods.custom_logo));
        if (logo) site.logoMediaId = logo;
        o.update("site", site);

        // Social profiles: the links of the social icons in the widgets.
        var profiles = [];
        var seen = {};
        for (var u in reMatchNoCase("https?://(www\.)?(facebook|twitter|x|instagram|linkedin|youtube|pinterest|houzz|tiktok)\.com/[A-Za-z0-9_./-]+", arguments.d.options.widget_text ?: "")) {
            var network = reReplaceNoCase(u, "^https?://(www\.)?([a-z]+)\.com.*$", "\2");
            if (network == "twitter") network = "x";
            if (structKeyExists(seen, network) || listLen(reReplace(u, "^https?://[^/]+", ""), "/") < 1) continue;
            seen[network] = true;
            arrayAppend(profiles, { network: network, url: replace(u, "http://", "https://") });
        }
        if (arrayLen(profiles)) o.set("social.profiles", profiles);

        // Custom CSS from the theme's options and the Customizer, without the rules for the old theme's markup.
        var css = (themeOpts.custom_css ?: "") & chr(10);
        for (var id in arguments.d.posts) if (arguments.d.posts[id].post_type == "custom_css" && arguments.d.posts[id].post_status == "publish") css &= arguments.d.posts[id].post_content & chr(10);
        var keep = [];
        for (var rule in reMatch("[^{}]+\{[^}]*\}", css)) {
            var sel = trim(listFirst(rule, "{"));
            if (reFindNoCase("edgtf|edgt-|tp-|slick|vc_|wpb|##menu-|qodef|eltd", sel)) continue;
            arrayAppend(keep, trim(rule));
        }
        if (arrayLen(keep)) {
            var head = o.get("code.head", "");
            var block = "<style>/* From the WordPress site */" & chr(10) & arrayToList(keep, chr(10)) & chr(10) & "</style>";
            if (!find("/* From the WordPress site */", head)) o.update("code", { head: trim(head & chr(10) & block), footer: o.get("code.footer", "") });
        }

        if (o.get("theme.active", "") == "classic" && (arguments.d.options.template ?: "") == "ratio") ratioToClassic(arguments.d, arguments.state, themeOpts, arguments.userId);
        importPlugins(arguments.d, arguments.state);
    }

    /** WordPress plugins DotCFPress has its own of: switched on, with their settings. */
    private void function importPlugins(required struct d, required struct state) {
        var active = unserialize(arguments.d.options.active_plugins ?: "");
        if (!isArray(active)) return;
        var slugs = arrayMap(active, function(x) { return listFirst(x, "/"); });
        var plugins = variables.app.plugins;
        if (arrayFind(slugs, "grandranker-importer") && structCount(plugins.info("grandranker"))) {
            var g = unserialize(arguments.d.options.grandranker_options ?: "");
            if (!isStruct(g)) g = {};
            var cat = "";
            for (var tt in arguments.state.terms) {
                var x = arguments.d.tt[tt] ?: {};
                if (!structIsEmpty(x) && x.taxonomy == "category" && x.term_id == val(g.category ?: 0)) {
                    var t = variables.app.content.getTermById(arguments.state.terms[tt]);
                    if (!isNull(local.t)) cat = t.slug;
                }
            }
            if (!plugins.isActive("grandranker")) plugins.activate("grandranker");
            plugins.saveSettings("grandranker", { feedUrl: arguments.d.options.grandranker_feed_url ?: "", postStatus: (g.post_status ?: "publish") == "publish" ? "published" : "draft",
                category: cat, frequency: g.frequency ?: "hourly", featuredImage: (g.featured_image ?: 1) == 1, updateExisting: (g.update_existing ?: 0) == 1, schema: (g.schema ?: 1) == 1 });
            // The feed was read just now on the old site: the next reading is due in its usual time.
            variables.app.options.set("grandranker.lastRun", variables.util.dbDate());
        }
        if (arrayFind(slugs, "markdown-for-ai-agents") && structCount(plugins.info("markdown-agents")) && !plugins.isActive("markdown-agents")) plugins.activate("markdown-agents");
    }

    /** The Ratio theme's options as the Classic theme's settings, and the footer's widgets as a page. */
    private void function ratioToClassic(required struct d, required struct state, required struct r, required numeric userId) {
        var s = variables.app.options.get("theme.settings.classic", {});
        if (!isStruct(s)) s = {};
        var header = r.header_type ?: "";
        s.headerStyle = find("standard", header) || find("box", header) ? "standard" : (find("centered", header) ? "centered" : "minimal");
        s.menuStyle = find("full-screen", header) ? "fullscreen" : "side";
        s.stickyHeader = listFind("fixed-on-scroll,sticky-header-on-scroll-up,sticky-header-on-scroll-down-up,fixed", r.header_behaviour ?: "") > 0;
        s.showSearch = len(r.search_type ?: "") > 0;
        s.showShare = (r.enable_social_share ?: "no") == "yes";
        s.showRelated = (r.blog_single_related_posts ?: "no") == "yes";
        s.portfolioRelated = (r.portfolio_single_show_related ?: "yes") == "yes";
        s.portfolioShowCategories = (r.portfolio_single_hide_categories ?: "no") != "yes";
        s.backToTop = (r.show_back_button ?: "yes") == "yes";
        // Ratio lays its content on a 1600px grid (the WPBakery rows marked "grid"), wider than Classic's default.
        s.contentWidth = len(r.initial_content_width ?: "") ? "87.5rem" : "100rem";
        s.pageTransitions = (r.smooth_page_transitions ?: "no") == "yes";
        var layouts = { "small-images": "small-images", "small-slider": "small-slider", "big-images": "big-images", "big-slider": "big-slider", "gallery": "gallery", "full-screen-slider": "fullscreen", "split-screen": "split" };
        if (structKeyExists(layouts, r.portfolio_single_template ?: "")) s.portfolioLayout = layouts[r.portfolio_single_template];
        s.cta = false;
        s.titleImage = false;
        // The phone number the pages link to most.
        var phones = {};
        for (var id in d.posts) for (var t in reMatchNoCase("tel:/*[0-9+() .-]{7,}", d.posts[id].post_content ?: "")) {
            var digits = reReplace(t, "[^0-9+]", "", "all");
            phones[digits] = (phones[digits] ?: 0) + 1;
        }
        var best = "";
        for (var ph in phones) if (!len(best) || phones[ph] > phones[best]) best = ph;
        if (len(best)) {
            s.phone = len(best) == 10 ? left(best, 3) & "-" & mid(best, 4, 3) & "-" & right(best, 4) : best;
            s.topBar = true;
            s.topBarText = "Call us:";
        } else s.topBar = (r.top_bar ?: "no") == "yes";
        // "Back to the portfolio": the page most projects go back to.
        var backs = {};
        for (var pid in d.meta) { var b = val(d.meta[pid].portfolio_single_back_to_link ?: 0); if (b && structKeyExists(state.posts, b)) backs[b] = (backs[b] ?: 0) + 1; }
        var top = 0;
        for (var bk in backs) if (!top || backs[bk] > backs[top]) top = bk;
        if (top) s.portfolioPage = state.posts[top];

        // The footer's widget columns as a page laid out with the builder.
        var widgets = unserialize(d.options.sidebars_widgets ?: "");
        if (isStruct(widgets)) {
            var cols = [];
            var n = val(r.footer_top_columns ?: 4);
            if (n < 1 || n > 6) n = 4;
            for (var i = 1; i <= n; i++) {
                var els = widgetElements(d, widgets["footer_column_" & i] ?: []);
                arrayAppend(cols, { id: newId(), settings: { span: int(12 / n) }, elements: els });
            }
            var hasWidgets = false;
            for (var c in cols) if (arrayLen(c.elements)) hasWidgets = true;
            if (hasWidgets) {
                var doc = { version: 1, sections: [{ id: newId(), settings: { width: "normal", padding: "none", gap: "l" }, columns: cols }] };
                var existing = val(state.footerPage ?: 0);
                if (existing && isNull(variables.app.content.getPost(existing))) existing = 0;
                var fid = variables.app.content.save({ id: existing, type: "page", status: "draft", title: "Footer", slug: "site-footer", blocks: serializeJSON(doc),
                    meta: { wpFooter: true } }, arguments.userId);
                state.footerPage = fid;
                s.footerPage = fid;
            }
            // The copyright line from the bottom widgets, as text.
            var bottom = "";
            for (var wid in widgets.footer_bottom_left ?: []) bottom &= variables.util.stripHtml(widgetText(d, wid));
            if (len(trim(bottom))) s.footerText = trim(bottom);
        }
        variables.app.options.set("theme.settings.classic", s);
    }

    /** A sidebar's widgets as builder elements: titles as headings, text and HTML as they were (links rewritten). */
    private array function widgetElements(required struct d, required array ids) {
        var out = [];
        for (var wid in arguments.ids) {
            var kind = reReplace(wid, "-[0-9]+$", "");
            var num = listLast(wid, "-");
            var all = unserialize(arguments.d.options["widget_" & kind] ?: "");
            if (!isStruct(all) || !structKeyExists(all, num)) continue;
            var w = all[num];
            if (len(trim(w.title ?: ""))) arrayAppend(out, { id: newId(), type: "heading", settings: { text: variables.util.e(decode(w.title)), level: 3 } });
            var body = kind == "custom_html" ? (w.content ?: "") : (kind == "text" ? (w.text ?: "") : "");
            if (kind == "nav_menu") continue;
            if (!len(trim(body))) continue;
            body = rewriteHtml(expandShortcodes(body));
            if (kind == "text" && !find("<", body)) arrayAppend(out, { id: newId(), type: "text", settings: { html: variables.bakery.autop(body) } });
            else arrayAppend(out, { id: newId(), type: "html", settings: { code: body } });
        }
        return out;
    }

    private string function widgetText(required struct d, required string wid) {
        var all = unserialize(arguments.d.options["widget_" & reReplace(arguments.wid, "-[0-9]+$", "")] ?: "");
        var w = isStruct(all) ? (all[listLast(arguments.wid, "-")] ?: {}) : {};
        return isStruct(w) ? (w.text ?: (w.content ?: "")) : "";
    }

    private struct function themeOptions(required struct d) {
        var r = unserialize(arguments.d.options["edgt_options_" & (arguments.d.options.template ?: "")] ?: (arguments.d.options["qode_options_" & (arguments.d.options.template ?: "")] ?: ""));
        return isStruct(r) ? r : {};
    }

    // ---------------------------------------------------------------- links, images and shortcodes in HTML

    /** What WpBakery.cfc needs from the importer. */
    private struct function context(required struct d, required struct state) {
        var me = { util: variables.util };
        me.media = function(wpId) { return mediaInfo(mediaId(val(wpId))); };
        me.mediaByUrl = function(url) { return mediaInfo(byUrl(url)); };
        me.link = function(url) { return linkOf(url); };
        me.html = function(html) { return rewriteHtml(expandShortcodes(html)); };
        me.slider = function(alias) { return sliderOf(alias); };
        me.form = function(wpId) { return variables.state.forms[wpId] ?: ""; };
        me.term = function(taxonomy, value) { return termSlug(taxonomy, value); };
        return me;
    }

    private numeric function mediaId(required numeric wpId) {
        return arguments.wpId > 0 ? val(variables.state.media[arguments.wpId] ?: (stateOf().media[arguments.wpId] ?: 0)) : 0;
    }

    private numeric function byUrl(required string url) {
        if (!findNoCase("wp-content/uploads/", arguments.url)) return 0;
        return mediaId(attachmentByUrl(variables.d ?: {}, arguments.url));
    }

    /** {id, src (a thumbnail for the editor), url (the full image), caption}, or {}. */
    private struct function mediaInfo(required numeric id) {
        if (!arguments.id) return {};
        var m = variables.app.media.get(arguments.id);
        if (isNull(local.m)) return {};
        return { id: m.id, src: variables.app.media.fileUrl(m, 320), url: variables.app.media.fileUrl(m), full: variables.app.media.fileUrl(m), caption: m.caption };
    }

    /** An address as the new site has it: the old site's own links relative, images to the library, tel:// fixed. */
    private string function linkOf(required string url) {
        var u = trim(arguments.url);
        if (!len(u)) return "";
        if (reFindNoCase("^tel:/*", u)) return "tel:" & reReplace(reReplaceNoCase(u, "^tel:/*", ""), "[^0-9+]", "", "all");
        if (findNoCase("wp-content/uploads/", u)) {
            var m = mediaInfo(byUrl(u));
            if (!structIsEmpty(m)) return m.url;
        }
        var host = variables.d.host ?: "";
        if (len(host)) u = reReplaceNoCase(u, "^https?://(www\.)?" & replace(host, ".", "\.", "all") & "(:[0-9]+)?(/|$)", "/");
        return u;
    }

    /** HTML with the old site's links made relative and its images pointed at the library (as <img data-media-id>). */
    private string function rewriteHtml(required string html) {
        var out = arguments.html;
        if (!len(out)) return out;
        // Images: the library's copy, with its id so the page gets every size.
        for (var tag in reMatchNoCase("<img\b[^>]*>", out)) {
            var src = reReplaceNoCase(tag, "^.*\bsrc\s*=\s*[""']([^""']+)[""'].*$", "\1");
            var wpId = val(reReplaceNoCase(tag, "^.*\bwp-image-([0-9]+).*$", "\1"));
            if (!reFindNoCase("wp-image-[0-9]", tag)) wpId = 0;
            var id = wpId ? mediaId(wpId) : 0;
            if (!id) id = byUrl(src);
            if (!id) continue;
            var m = mediaInfo(id);
            var alt = reFindNoCase("\balt\s*=\s*""", tag) ? reReplaceNoCase(tag, "^.*\balt\s*=\s*""([^""]*)"".*$", "\1") : "";
            var cls = reFindNoCase("\bclass\s*=\s*""", tag) ? reReplaceNoCase(tag, "^.*\bclass\s*=\s*""([^""]*)"".*$", "\1") : "";
            var w = val(reReplaceNoCase(tag, "^.*\bwidth\s*=\s*[""']?([0-9]+).*$", "\1"));
            if (!reFindNoCase("\bwidth\s*=", tag)) w = 0;
            var sizes = w > 0 && w < 700 ? ' data-sizes="' & w & 'px"' : "";
            var keepCls = trim(reReplace(cls, "\b(wp-image-[0-9]+|size-[a-z_-]+)\b", "", "all"));
            out = replace(out, tag, '<img src="#m.url#" data-media-id="#id#" alt="#alt#"#len(keepCls) ? ' class="' & keepCls & '"' : ''##sizes#>', "all");
        }
        // Other addresses of uploads (links to images, CSS backgrounds).
        for (var u in reMatchNoCase("https?://[^""'\s)<>]*wp-content/uploads/[^""'\s)<>]+", out)) {
            var mm = mediaInfo(byUrl(u));
            if (!structIsEmpty(mm)) out = replace(out, u, mm.url, "all");
        }
        // The old site's own links.
        var host = variables.d.host ?: "";
        if (len(host)) out = reReplaceNoCase(out, "(href|src|action)=([""'])https?://(www\.)?" & replace(host, ".", "\.", "all") & "(/[^""']*)?\2", "\1=\2\4\2", "all");
        out = reReplaceNoCase(out, "(href=[""'])tel:/+", "\1tel:", "all");
        out = replace(out, "href=""""", "href=""/""", "all");
        return out;
    }

    /** WordPress's own shortcodes in classic content, as DotCFPress's. */
    private string function expandShortcodes(required string html) {
        var out = arguments.html;
        // [caption id="attachment_5" align="alignnone" width="300"]<img …> Text[/caption] → a figure.
        out = reReplaceNoCase(out, "\[caption[^\]]*\]\s*((<a[^>]*>)?\s*<img[^>]*>\s*(</a>)?)\s*([\s\S]*?)\[/caption\]", "<figure class=""wp-caption"">\1<figcaption>\4</figcaption></figure>", "all");
        // [gallery ids="1,2,3"] with the library's ids.
        for (var g in reMatchNoCase("\[gallery[^\]]*\]", out)) {
            var ids = reReplaceNoCase(g, "^.*\bids=""([0-9,\s]+)"".*$", "\1");
            if (ids == g) continue;
            var mine = [];
            for (var x in listToArray(ids)) { var id = mediaId(val(x)); if (id) arrayAppend(mine, id); }
            out = replace(out, g, arrayLen(mine) ? '[gallery ids="#arrayToList(mine)#"]' : "", "one");
        }
        // [embed]https://youtube…[/embed] and bare video links on a line of their own.
        out = reReplaceNoCase(out, "\[embed[^\]]*\]([^\[]+)\[/embed\]", "\1", "all");
        out = reReplaceNoCase(out, "(^|\n)\s*(https?://(www\.)?(youtube\.com/watch\?v=|youtu\.be/)([A-Za-z0-9_-]+)[^\s<]*)\s*(\n|$)", "\1[youtube id=""\5""]\6", "all");
        return out;
    }

    // ---------------------------------------------------------------- sliders

    /** A Slider Revolution slider as the builder's slider settings ({} when there is none of that name). */
    private struct function sliderOf(required string alias) {
        var slider = {};
        for (var s in variables.d.sliders) if (lCase(s.alias ?: "") == lCase(arguments.alias)) slider = s;
        if (structIsEmpty(slider)) return {};
        var slides = arrayFilter(variables.d.slides, function(x) { return x.slider_id == slider.id; });
        arraySort(slides, function(a, b) { return val(a.slide_order) - val(b.slide_order); });
        var items = [];
        var titleColor = "";
        var hint = "";
        var delay = 0;
        for (var sl in slides) {
            var params = variables.util.fromJson(sl.params ?: "", {});
            if (isStruct(params) && (params.publish ?: (params.state ?: "published")) == "unpublished") continue;
            var item = { mediaId: 0, mediaIdSrc: "", eyebrow: "", title: "", text: "", buttonText: "", url: "", buttonText2: "", url2: "" };
            var bg = isStruct(params) ? (params.bg ?: {}) : {};
            var img = mediaInfo(mediaId(val(bg.imageId ?: 0)));
            if (structIsEmpty(img) && len(bg.image ?: "")) img = mediaInfo(byUrl(bg.image));
            if (!structIsEmpty(img)) { item.mediaId = img.id; item.mediaIdSrc = img.src; }
            if (isStruct(params) && isStruct(params.timeline ?: "")) delay = max(delay, val(params.timeline.delay ?: 0));
            var layers = variables.util.fromJson(sl.layers ?: "", {});
            var texts = [];
            var buttons = [];
            if (isStruct(layers)) for (var k in layers) {
                var L = layers[k];
                if (!isStruct(L) || (L.type ?: "") != "text") continue;
                var raw = trim(L.text ?: "");
                if (!len(raw)) continue;
                var link = "";
                if (isStruct(L.actions ?: "") && isArray(L.actions.action ?: "")) for (var act in L.actions.action) if (len(act.image_link ?: "")) link = act.image_link;
                if (reFindNoCase("^\[(edgtf_button|vc_btn)", raw)) {
                    var ba = variables.bakery.attrs(reReplace(raw, "^\[[a-z_]+\s*|\]$", "", "all"));
                    var href = len(link) ? link : (ba.link ?: "");
                    if (href == "##") href = "";
                    arrayAppend(buttons, { text: ba.text ?: "", url: linkOf(href) });
                    continue;
                }
                var plain = trim(variables.util.stripHtml(raw));
                if (reFindNoCase("^scroll", plain)) { hint = plain; continue; }
                var size = isStruct(L.idle ?: "") && isStruct(L.idle.fontSize ?: "") ? val(L.idle.fontSize.d.v ?: 0) : 0;
                var y = isStruct(L.position ?: "") && isStruct(L.position.y ?: "") ? val(L.position.y.d.v ?: 0) : 0;
                var color = isStruct(L.idle ?: "") && isStruct(L.idle.color ?: "") ? (L.idle.color.d.v ?: "") : "";
                arrayAppend(texts, { text: plain, size: size, y: y, color: color });
            }
            if (arrayLen(texts)) {
                arraySort(texts, function(a, b) { return b.size - a.size; });
                item.title = texts[1].text;
                if (!len(titleColor) && reFind("^##[0-9a-fA-F]{3,8}$", texts[1].color)) titleColor = texts[1].color;
                var others = arraySlice(texts, 2);
                arraySort(others, function(a, b) { return a.y - b.y; });
                if (arrayLen(others)) item.eyebrow = others[1].text;
                if (arrayLen(others) > 1) item.text = arrayToList(arrayMap(arraySlice(others, 2), function(x) { return x.text; }), " · ");
            }
            if (arrayLen(buttons)) { item.buttonText = buttons[1].text; item.url = buttons[1].url; }
            if (arrayLen(buttons) > 1) { item.buttonText2 = buttons[2].text; item.url2 = buttons[2].url; }
            arrayAppend(items, item);
        }
        if (!arrayLen(items)) return {};
        return { items: items, height: "l", align: "center", overlay: 20, autoplay: delay ? max(2, round(delay / 1000)) : 6, titleColor: titleColor, scrollHint: hint, firstIsH1: false };
    }

    // ---------------------------------------------------------------- helpers

    /** What was imported before, by WordPress id. */
    private struct function stateOf() {
        if (structKeyExists(variables, "state") && isStruct(variables.state)) return variables.state;
        var s = variables.app.options.get("import.wordpress", {});
        if (!isStruct(s)) s = {};
        for (var k in ["media", "posts", "terms", "forms"]) if (!isStruct(s[k] ?: "")) s[k] = {};
        variables.state = s;
        return s;
    }

    private void function saveState(required struct state) { variables.app.options.set("import.wordpress", arguments.state); }

    /** Forgets what was imported (the next import adds everything again). */
    public void function forget() { variables.app.options.set("import.wordpress", {}); structDelete(variables, "state"); }

    public any function unserialize(any value) {
        if (!structKeyExists(variables, "php")) variables.php = new WpDump();
        return variables.php.unserialize(arguments.value ?: "");
    }

    /** HTML entities WordPress leaves in titles, as characters. */
    private string function decode(any text = "") {
        var s = toString(arguments.text ?: "");
        if (!find("&", s)) return s;
        s = replaceList(s, "&amp;,&##038;,&quot;,&##039;,&##39;,&lt;,&gt;,&nbsp;,&##8211;,&##8212;,&##8216;,&##8217;,&##8220;,&##8221;,&##8230;,&ndash;,&mdash;,&rsquo;,&lsquo;,&rdquo;,&ldquo;,&hellip;",
            "&,&,"",',',<,>, ,–,—,‘,’,“,”,…,–,—,’,‘,”,“,…");
        // Any other numeric entity: &#233; or &#xE9;.
        var guard = 0;
        while (guard++ < 500) {
            var m = reFindNoCase("&##(x?)([0-9a-f]+);", s, 1, true);
            if (m.pos[1] == 0) break;
            var code = m.len[2] > 0 ? inputBaseN(mid(s, m.pos[3], m.len[3]), 16) : val(mid(s, m.pos[3], m.len[3]));
            s = left(s, m.pos[1] - 1) & (code > 0 ? chr(code) : "") & mid(s, m.pos[1] + m.len[1], len(s));
        }
        return s;
    }

    private void function warn(required string text) {
        if (arrayLen(variables.report.warnings) < 200 && !arrayFind(variables.report.warnings, arguments.text)) arrayAppend(variables.report.warnings, arguments.text);
    }

    private string function newId() { return lCase(left(replace(createUUID(), "-", "", "all"), 10)); }

}
