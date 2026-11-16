/**
 * What DotCFPress does with the AI set up in Settings, AI (see Llm):
 *   describeMedia    alt text, title, caption, description and tags of an image (vision)
 *   analyzePost      reading level, audience, reading time, summary, topics, SEO title/description/keyword, tags
 *   draftFromSources a new original draft on a topic, informed by reference pages (a competitor's, say), illustrated
 *                    with images from the library chosen by their tags
 */
component {

    public any function init(required any app) {
        variables.app = arguments.app;
        return this;
    }

    public struct function describeMedia(required numeric id) {
        var app = variables.app;
        var m = app.media.get(arguments.id);
        if (isNull(local.m) || left(m.mime, 6) != "image/") throw(type = "DotCFPress.Invalid", message = "Only images can be described");
        var look = visual(m);
        var schema = {
            "type": "object",
            "properties": {
                "alt": { "type": "string", "description": "Alternative text for screen readers: what the image shows, at most 125 characters, no 'image of'." },
                "title": { "type": "string", "description": "A short title, 2 to 6 words." },
                "caption": { "type": "string", "description": "One sentence a reader would see under the image." },
                "description": { "type": "string", "description": "2 to 4 sentences: subjects, setting, colours, style, mood, any text in it." },
                "tags": { "type": "array", "items": { "type": "string" }, "description": "6 to 14 lower-case tags of one or two words: subjects, setting, colours, style, mood, use." }
            },
            "required": ["alt", "title", "caption", "description", "tags"],
            "additionalProperties": false
        };
        var result = app.llm.json(
            "You write accurate, accessible image metadata for the media library of the website " & siteName() & ". Describe only what is visible.",
            "Describe this image. The tags are used later to choose images that fit an article, so make them specific and useful for that." & look.note,
            schema, withLook(look, { maxTokens: 2000, effort: "low" }));
        var tags = [];
        for (var t in result.tags ?: []) {
            t = lCase(trim(reReplace(t, "[^\w\s-]", "", "all")));
            if (len(t) && !arrayFind(tags, t)) arrayAppend(tags, left(t, 60));
        }
        app.media.update(arguments.id, { alt: left(result.alt ?: "", 300), title: left(result.title ?: m.title, 200),
            caption: result.caption ?: "", description: result.description ?: "", tags: tags, described_by: "ai" });
        return app.media.get(arguments.id);
    }

    public struct function analyzePost(required numeric id) {
        var app = variables.app;
        var p = app.content.getPost(arguments.id);
        if (isNull(local.p)) throw(type = "DotCFPress.Invalid", message = "No such post");
        var text = app.util.stripHtml(reReplace(p.content, "\[[^\]]+\]", " ", "all"));
        var schema = {
            "type": "object",
            "properties": {
                "readingLevel": { "type": "string", "enum": ["Beginner", "Intermediate", "Advanced", "Expert"] },
                "gradeLevel": { "type": "string", "description": "US school grade the text reads at, e.g. 8 or 12+" },
                "audience": { "type": "string", "description": "Who it is written for, one short phrase" },
                "readingMinutes": { "type": "integer" },
                "summary": { "type": "string", "description": "2 sentences" },
                "keyTopics": { "type": "array", "items": { "type": "string" } },
                "suggestedTags": { "type": "array", "items": { "type": "string" } },
                "seoTitle": { "type": "string", "description": "At most 60 characters" },
                "seoDescription": { "type": "string", "description": "120 to 155 characters" },
                "focusKeyword": { "type": "string" },
                "improvements": { "type": "array", "items": { "type": "string" }, "description": "Up to 5 concrete ways to make it clearer or more useful" }
            },
            "required": ["readingLevel", "gradeLevel", "audience", "readingMinutes", "summary", "keyTopics", "suggestedTags", "seoTitle", "seoDescription", "focusKeyword", "improvements"],
            "additionalProperties": false
        };
        var result = app.llm.json(
            "You are an experienced editor. You judge how hard an article is to read and who it suits, and suggest how it can be found in search.",
            "Title: " & p.title & chr(10) & chr(10) & "Article:" & chr(10) & text,
            schema, { maxTokens: 4000, effort: "low" });
        var minutes = val(result.readingMinutes ?: 0);
        app.db.update("posts", arguments.id, {
            reading_level: result.readingLevel ?: "",
            reading_grade: left(result.gradeLevel ?: "", 10),
            reading_minutes: minutes > 0 ? minutes : p.reading_minutes,
            analysis: serializeJSON({ source: "ai", model: app.llm.model(), at: app.util.dbDate(), result: result })
        });
        return result;
    }

    /**
     * A draft post: input {topic, urls (up to 5), notes, tone, words, status}. Returns {id, title, sources}.
     * The references are read for what the topic needs; the article is written new.
     */
    public struct function draftFromSources(required struct input, numeric userId = 0) {
        var app = variables.app;
        var util = app.util;
        var topic = trim(arguments.input.topic ?: "");
        var urls = [];
        for (var u in util.splitList(arguments.input.urls ?: "", chr(10) & chr(13) & ", ")) if (reFindNoCase("^https?://", u)) arrayAppend(urls, u);
        if (!len(topic) && !arrayLen(urls)) throw(type = "DotCFPress.Invalid", message = "Give a topic, reference addresses, or both");
        if (arrayLen(urls) > 5) urls = arraySlice(urls, 1, 5);

        var sources = [];
        for (var address in urls) arrayAppend(sources, fetchSource(address));
        var readable = arrayFilter(sources, function(s) { return len(s.text) > 200; });

        var refs = "";
        var i = 0;
        for (var s in readable) {
            i++;
            refs &= chr(10) & "<reference index=""#i#"" url=""#s.url#"">" & chr(10) & "Title: " & s.title & chr(10) & s.text & chr(10) & "</reference>" & chr(10);
        }
        var words = min(4000, max(300, val(arguments.input.words ?: 1200)));
        var schema = {
            "type": "object",
            "properties": {
                "title": { "type": "string" },
                "slug": { "type": "string" },
                "excerpt": { "type": "string", "description": "1 to 2 sentences" },
                "seoTitle": { "type": "string", "description": "At most 60 characters" },
                "seoDescription": { "type": "string", "description": "120 to 155 characters" },
                "focusKeyword": { "type": "string" },
                "categories": { "type": "array", "items": { "type": "string" } },
                "tags": { "type": "array", "items": { "type": "string" } },
                "featuredImageId": { "type": "integer", "description": "An id from the media catalog, or 0" },
                "contentHtml": { "type": "string" },
                "editorNotes": { "type": "string", "description": "What the editor should check or add (facts to verify, quotes, data)" }
            },
            "required": ["title", "slug", "excerpt", "seoTitle", "seoDescription", "focusKeyword", "categories", "tags", "featuredImageId", "contentHtml", "editorNotes"],
            "additionalProperties": false
        };
        var system = "You are a senior writer and editor for the website " & siteName() & " (" & app.options.get("site.tagline", "") & "). "
            & "You write original articles that are more useful, accurate and complete than what already ranks for a topic. "
            & "Reference pages are research material, often competitors: learn what readers need from them, find what they miss, and write your own article. "
            & "Never copy their sentences, structure or distinctive phrasing, never mention or link them, and do not present their claims as your own findings; "
            & "list facts that need checking in editorNotes. Write clean HTML using only p, h2, h3, ul, ol, li, strong, em, blockquote, a, table, thead, tbody, tr, th, td "
            & "(no h1: the title is shown separately; no inline styles, scripts or classes). "
            & "Where a picture helps, place an image from the media catalog with <img data-media-id=""ID"" alt=""…""> using only ids from the catalog; never invent ids.";
        var prompt = "Topic: " & (len(topic) ? topic : "the subject the references cover") & chr(10)
            & "Length: about " & words & " words." & chr(10)
            & "Tone: " & (len(trim(arguments.input.tone ?: "")) ? arguments.input.tone : "clear, friendly and expert") & chr(10)
            & (len(trim(arguments.input.notes ?: "")) ? "Editor's notes: " & arguments.input.notes & chr(10) : "")
            & "Existing categories: " & arrayToList(arrayMap(app.content.listTerms("category"), function(t) { return t.name; }), ", ") & chr(10)
            & "Existing tags: " & arrayToList(arrayMap(app.content.listTerms("tag"), function(t) { return t.name; }), ", ") & chr(10)
            & "Media catalog (id, alt, description, tags): " & serializeJSON(app.media.catalog(80)) & chr(10)
            & (len(refs) ? chr(10) & "References:" & refs : "");
        var result = app.llm.json(system, prompt, schema, { maxTokens: 16000 });

        var content = cleanHtml(result.contentHtml ?: "");
        // Images the model placed must exist; others go.
        for (var tag in reMatchNoCase("<img\b[^>]*>", content)) {
            var mediaId = val(reReplace(tag, "^[\s\S]*data-media-id=""(\d+)""[\s\S]*$", "\1"));
            if (mediaId == 0 || isNull(app.media.get(mediaId))) content = replace(content, tag, "", "all");
        }
        var featured = val(result.featuredImageId ?: 0);
        if (featured > 0 && isNull(app.media.get(featured))) featured = 0;

        var id = app.content.save({
            type: "post", status: "draft", title: result.title ?: topic, slug: result.slug ?: "", excerpt: result.excerpt ?: "",
            content: content, seo_title: result.seoTitle ?: "", seo_description: result.seoDescription ?: "",
            focus_keyword: result.focusKeyword ?: "", featured_media_id: featured,
            categories: result.categories ?: [], tags: result.tags ?: []
        }, arguments.userId);
        var notes = trim(result.editorNotes ?: "");
        return { id: id, title: result.title ?: topic, notes: notes,
                 sources: arrayMap(sources, function(s) { return { url: s.url, title: s.title, ok: len(s.text) > 200, error: s.error, trimmed: s.trimmed }; }) };
    }

    // ---------------------------------------------------------------- helpers

    /** {url, title, text, error, trimmed}: the readable text of a page, at most 20,000 characters of it. */
    public struct function fetchSource(required string address) {
        var out = { url: arguments.address, title: "", text: "", error: "", trimmed: false };
        try {
            var res = {};
            cfhttp(url = arguments.address, method = "GET", timeout = 25, redirect = true, result = "local.res", charset = "utf-8", throwOnError = false) {
                cfhttpparam(type = "header", name = "User-Agent", value = "Mozilla/5.0 (compatible; DotCFPress/#variables.app.version#; +#variables.app.siteUrl()#)");
                cfhttpparam(type = "header", name = "Accept", value = "text/html,application/xhtml+xml");
            }
            var code = val(listFirst(res.statusCode ?: "0", " "));
            if (code < 200 || code >= 300) { out.error = "answered " & (res.statusCode ?: "nothing"); return out; }
            var html = toString(res.fileContent);
            out.title = variables.app.util.titleOf(html);
            var text = variables.app.util.mainText(html);
            if (len(text) > 20000) { text = left(text, 20000); out.trimmed = true; }
            out.text = text;
        } catch (any e) {
            out.error = e.message;
        }
        return out;
    }

    /** Only the elements an article needs: no scripts, frames, styles, event handlers or javascript: links. */
    public string function cleanHtml(required string html) {
        var h = arguments.html;
        h = reReplaceNoCase(h, "<(script|style|iframe|object|embed|form|input|button|textarea|select|link|meta)\b[^>]*>([\s\S]*?</\1>)?", "", "all");
        h = reReplaceNoCase(h, "\s+on[a-z]+\s*=\s*(""[^""]*""|'[^']*'|[^\s>]+)", "", "all");
        h = reReplaceNoCase(h, "\s+style\s*=\s*(""[^""]*""|'[^']*')", "", "all");
        h = reReplaceNoCase(h, "(href|src)\s*=\s*([""'])\s*javascript:[^""']*\2", "\1=\2##\2", "all");
        h = reReplaceNoCase(h, "</?h1\b[^>]*>", "", "all");
        return trim(h);
    }

    /**
     * What the model gets to look at: {opts: the image for llm.json(), note: text added to the prompt}. A raster image is
     * sent as a JPEG preview; an SVG (which vision models don't take, and DotCF can't draw) as its markup, which shows its
     * shapes, colours, text and the names its author gave the parts.
     */
    private struct function visual(required struct media) {
        if (!variables.app.media.isVector(arguments.media)) return { opts: { image: previewJpeg(arguments.media), mediaType: "image/jpeg" }, note: "" };
        var markup = fileRead(variables.app.path(arguments.media.file), "utf-8");
        markup = reReplace(markup, "<!--dp-meta-->[\s\S]*?<!--/dp-meta-->", "", "all");
        // Long path data says little; keep the structure, text and colours within what is worth sending.
        markup = reReplace(markup, '(\sd="[^"]{120})[^"]*"', '\1…"', "all");
        return { opts: {}, note: chr(10) & chr(10) & "The image is an SVG vector graphic (a logo, icon, diagram or illustration), given as its markup. "
            & "Work out what it depicts from its shapes, colours, any text and the ids and class names in it; say only what you can tell from them."
            & chr(10) & chr(10) & left(markup, 30000) };
    }

    private struct function withLook(required struct look, required struct opts) {
        var o = duplicate(arguments.look.opts);
        structAppend(o, arguments.opts, true);
        return o;
    }

    /** The image as a JPEG at most 1024 pixels wide (what a vision model needs, and small to send). */
    // ---------------------------------------------------------------- image SEO (Media, Image SEO)

    /**
     * Looks at an image and fills in what its record lacks: tags for every object it shows and the kind of space it is
     * (kitchen, bathroom…), and alt text, title, caption and description where they are missing (a description
     * shorter than opts.minWords counts as missing). opts: minWords (12), embed (true: also write it into the files).
     */
    public struct function optimizeImage(required numeric id, struct opts = {}) {
        var app = variables.app;
        var m = app.media.get(arguments.id);
        if (isNull(local.m) || left(m.mime, 6) != "image/") throw(type = "DotCFPress.Invalid", message = "Only images can be optimized");
        var pages = pagesUsing(m.id);
        var schema = {
            "type": "object",
            "properties": {
                "scene": { "type": "array", "items": { "type": "string" }, "description": "1 to 3 lower-case words for what kind of place or picture this is: kitchen, bathroom, ensuite, basement, laundry room, closet, living room, exterior, showroom, before and after, team, logo…" },
                "objects": { "type": "array", "items": { "type": "string" }, "description": "Every distinct object you can identify, lower case, singular, one to three words each (island, pendant light, quartz countertop, bar stool, range hood, subway tile backsplash…). 5 to 30." },
                "tags": { "type": "array", "items": { "type": "string" }, "description": "4 to 10 more lower-case tags: style, colours, materials, finishes, mood (modern, white shaker cabinets, brushed gold hardware…)." },
                "alt": { "type": "string", "description": "Alternative text for screen readers: what the image shows, at most 125 characters, no 'image of'." },
                "title": { "type": "string", "description": "A short, descriptive title, 3 to 8 words." },
                "caption": { "type": "string", "description": "One sentence a reader would see under the image." },
                "description": { "type": "string", "description": "2 to 4 sentences for search engines and the media library: the space, the main features, materials and colours." }
            },
            "required": ["scene", "objects", "tags", "alt", "title", "caption", "description"],
            "additionalProperties": false
        };
        var known = [];
        if (len(trim(m.title)) && !looksLikeFileName(m.title)) arrayAppend(known, "Title: " & m.title);
        if (len(trim(m.alt))) arrayAppend(known, "Alt text: " & m.alt);
        if (len(trim(m.caption))) arrayAppend(known, "Caption: " & m.caption);
        if (len(trim(m.description))) arrayAppend(known, "Description: " & m.description);
        if (arrayLen(pages)) arrayAppend(known, "Pages that show it: " & arrayToList(pages, "; "));
        var look = visual(m);
        var result = app.llm.json(
            "You write accurate image metadata for the website " & siteName() & ", for search engines and screen readers. Describe only what is visible. "
                & "Use a place name only when the pages that show the image name it; never invent one.",
            "Identify everything in this image and describe it." & (arrayLen(known) ? chr(10) & chr(10) & "What is already known about it:" & chr(10) & arrayToList(known, chr(10)) : "") & look.note,
            schema, withLook(look, { maxTokens: 2500, effort: "low" }));
        return applyImageSeo(arguments.id, result, arguments.opts);
    }

    /** Saves what optimizeImage() found: only into empty (or too short) fields, tags added to the ones it has. */
    public struct function applyImageSeo(required numeric id, required struct result, struct opts = {}) {
        var app = variables.app;
        var m = app.media.get(arguments.id);
        if (isNull(local.m)) throw(type = "DotCFPress.Invalid", message = "No such image");
        var minWords = max(1, val(arguments.opts.minWords ?: 12));
        var data = {};
        var r = arguments.result;
        if (!len(trim(m.alt)) && len(trim(r.alt ?: ""))) data.alt = left(trim(r.alt), 300);
        if ((!len(trim(m.title)) || looksLikeFileName(m.title)) && len(trim(r.title ?: ""))) data.title = left(trim(r.title), 200);
        if (!len(trim(m.caption ?: "")) && len(trim(r.caption ?: ""))) data.caption = trim(r.caption);
        if (app.util.wordCount(m.description ?: "") < minWords && len(trim(r.description ?: ""))) data.description = trim(r.description);
        // Tags: the kind of space first, then the objects, then style; added to the ones a person or the AI gave before.
        // Tags made from the file's name (before anything described it) are replaced.
        var tags = [];
        var add = function(list) {
            for (var t in isArray(list) ? list : []) {
                t = lCase(trim(reReplace(t, "[^\w\s&'-]", "", "all")));
                if (len(t) && len(t) <= 60 && !arrayFind(tags, t)) arrayAppend(tags, t);
            }
        };
        add(r.scene ?: []);
        add(r.objects ?: []);
        add(r.tags ?: []);
        if (len(m.described_by ?: "")) add(app.media.tagsOf(m));
        if (arrayLen(tags) > 50) tags = arraySlice(tags, 1, 50);
        data.tags = tags;
        data.described_by = "ai";
        app.media.update(arguments.id, data);
        var embedded = (arguments.opts.embed ?: true) == true ? embedImageMeta(arguments.id) : 0;
        return { id: arguments.id, filled: arrayFilter(structKeyArray(data), function(k) { return !listFind("tags,described_by", k); }), tags: tags, embedded: embedded };
    }

    /** Writes the record's title, description, alt text, caption and tags into each of its files (XMP); returns how many. */
    public numeric function embedImageMeta(required numeric id) {
        var app = variables.app;
        var m = app.media.get(arguments.id);
        if (isNull(local.m)) return 0;
        var meta = { title: m.title, description: m.description, alt: m.alt, caption: m.caption, keywords: app.media.tagsOf(m),
                     creator: siteName(), rights: "© " & siteName() };
        var files = [m.file];
        var v = isStruct(m.variants) ? m.variants : {};
        for (var w in v.webp ?: []) if (!arrayFind(files, w.file)) arrayAppend(files, w.file);
        if (isStruct(v.fallback ?: "") && !arrayFind(files, v.fallback.file)) arrayAppend(files, v.fallback.file);
        var writer = new core.ImageMeta();
        var n = 0;
        for (var f in files) {
            try { if (writer.embed(app.path(f), meta)) n++; }
            catch (any e) { cflog(file = "dotcfpress", type = "warning", text = "Writing metadata into #f# failed: #e.message#"); }
        }
        return n;
    }

    /** Titles of published pages that show the image (as featured image, in their content or gallery), for context. */
    private array function pagesUsing(required numeric mediaId) {
        var id = arguments.mediaId;
        var out = [];
        for (var r in variables.app.db.rows("SELECT title, featured_media_id, content LIKE :inContent AS in_content, meta FROM {posts} WHERE status = 'published' AND (featured_media_id = :id OR content LIKE :inContent OR meta LIKE :inMeta) LIMIT 40",
            { id: { value: id, cfsqltype: "integer" }, inContent: '%data-media-id="#id#"%', inMeta: '%#id#%' })) {
            // meta matches on the digits alone (12 is in 123): there, only a gallery that lists this id counts.
            var inGallery = reFind("[\[,]\s*""?#id#""?\s*[,\]]", r.meta ?: "") > 0;
            if (r.featured_media_id != id && !val(r.in_content) && !inGallery) continue;
            arrayAppend(out, variables.app.util.stripHtml(r.title));
            if (arrayLen(out) >= 4) break;
        }
        return out;
    }

    /** A title that is really a file name: no spaces, or a camera's name for it (IMG_1234, DSC01234, PXL_2024…). */
    public boolean function looksLikeFileName(required string title) {
        var t = trim(arguments.title);
        if (!len(t)) return true;
        if (reFindNoCase("^(img|dsc|dscn|pxl|photo|image|screenshot|screen shot|whatsapp image)[\s_-]*\d", t)) return true;
        return !find(" ", t) && reFind("[-_]", t) > 0;
    }

    private binary function previewJpeg(required struct media) {
        var app = variables.app;
        var source = app.path(reReplace(app.media.fileUrl(arguments.media, 1024), "^/", ""));
        var img = imageRead(source);
        if (imageGetWidth(img) > 1024) imageScaleToFit(img, 1024, "");
        var temp = getTempDirectory() & "/dp-describe-" & app.util.randomToken(8) & ".jpg";
        imageWrite(img, temp, 0.85, true);
        try {
            return fileReadBinary(temp);
        } finally {
            fileDelete(temp);
        }
    }

    private string function siteName() {
        return variables.app.options.get("site.title", "this site");
    }

}
