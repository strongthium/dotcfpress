/**
 * The media library. Images are re-encoded on upload: scaled to at most media.maxWidth, written as WebP at every width
 * in media.widths (smaller than the image) plus one JPEG or PNG fallback, without their camera metadata (location
 * included). Pages then get <picture> with srcset, sizes, width and height, so browsers fetch the smallest file
 * that is sharp enough and the layout doesn't shift. GIFs (animation) and PDFs are kept as uploaded. SVGs stay vectors
 * (sharp at any size): they are made safe (core/Svg.cfc: no scripts, handlers or outside references) and kept as one file.
 *
 * Files go to /uploads/yyyy/mm/, which the site must be allowed to write: in DotCF, Sites, the site, Security,
 * Writable, add the folder "uploads".
 */
component {

    variables.imageTypes = "jpg,jpeg,png,webp,gif,svg";
    variables.otherTypes = "pdf";

    public any function init(required any app) {
        variables.app = arguments.app;
        return this;
    }

    // ---------------------------------------------------------------- reading

    /** An item by id. Read once per request: a page shows the logo, featured images and content images, often twice. */
    public any function get(required numeric id) {
        if (arguments.id <= 0) return javacast("null", "");
        var cache = variables.app.db.cache("media");
        var key = int(arguments.id);
        if (!structKeyExists(cache, key)) {
            var m = variables.app.db.row("SELECT * FROM {media} WHERE id = :id", { id: { value: key, cfsqltype: "integer" } });
            if (!isNull(local.m)) m.variants = variables.app.util.fromJson(m.variants, {});
            cache[key] = isNull(local.m) ? false : m;
        }
        return isStruct(cache[key]) ? cache[key] : javacast("null", "");
    }

    /** Reads the items not yet read in this request in one query, so get() on any of them costs nothing. */
    public void function preload(required array ids) {
        var cache = variables.app.db.cache("media");
        var missing = [];
        for (var id in arguments.ids) if (val(id) > 0 && !structKeyExists(cache, int(id)) && !arrayFind(missing, int(id))) arrayAppend(missing, int(id));
        if (!arrayLen(missing)) return;
        for (var m in variables.app.db.rows("SELECT * FROM {media} WHERE id IN (:ids)", { ids: { value: arrayToList(missing), list: true, cfsqltype: "integer" } })) {
            m.variants = variables.app.util.fromJson(m.variants, {});
            cache[int(m.id)] = m;
        }
        for (var x in missing) if (!structKeyExists(cache, x)) cache[x] = false;
    }

    /** The media ids a text names: data-media-id="5" in HTML, "mediaId": 5 / "bgImage": 5 / "mediaIds": [5, 6] in a layout. */
    public array function idsIn(required string text) {
        var out = [];
        for (var hit in reMatchNoCase("data-media-id=""\d+""|""(mediaId|bgImage|imageId)"":\s*""?\d+|""mediaIds"":\s*(\[[^\]]*\]|""[0-9,\s]*"")", arguments.text))
            for (var n in reMatch("\d+", reReplaceNoCase(hit, "^""?[a-z-]+""?[:=]\s*", ""))) arrayAppend(out, n);
        return out;
    }

    /** {items, total, pages}; search looks in title, alt, description, tags, the uploaded name and the file name. */
    public struct function list(struct opts = {}) {
        var o = { page: 1, perPage: 40, search: "", tag: "", imagesOnly: false, unused: false };
        structAppend(o, arguments.opts, true);
        var where = [];
        var params = {};
        if (len(trim(o.search))) {
            arrayAppend(where, "(title LIKE :q OR alt LIKE :q OR description LIKE :q OR tags LIKE :q OR original_name LIKE :q OR file LIKE :q)");
            params.q = "%" & trim(o.search) & "%";
        }
        if (len(trim(o.tag))) { arrayAppend(where, "tags LIKE :tag"); params.tag = '%"' & lCase(trim(o.tag)) & '"%'; }
        if (o.imagesOnly) arrayAppend(where, "mime LIKE 'image/%'");
        if (o.unused) {
            // Not used yet: nothing (pages, posts, layouts, galleries, featured images, settings) refers to it.
            var used = usedIds();
            if (arrayLen(used)) arrayAppend(where, "id NOT IN (" & arrayToList(used) & ")");
        }
        var w = arrayLen(where) ? " WHERE " & arrayToList(where, " AND ") : "";
        var total = val(variables.app.db.scalar("SELECT COUNT(*) FROM {media}" & w, params, 0));
        params.limit = { value: o.perPage, cfsqltype: "integer" };
        params.offset = { value: (max(1, o.page) - 1) * o.perPage, cfsqltype: "integer" };
        var items = variables.app.db.rows("SELECT * FROM {media}" & w & " ORDER BY created_at DESC, id DESC LIMIT :limit OFFSET :offset", params);
        for (var m in items) m.variants = variables.app.util.fromJson(m.variants, {});
        return { items: items, total: total, pages: max(1, ceiling(total / o.perPage)) };
    }

    /** Every tag with how many items have it, most used first. */
    public array function allTags() {
        var counts = {};
        for (var r in variables.app.db.rows("SELECT tags FROM {media} WHERE tags <> ''")) {
            for (var t in tagsOf(r)) counts[t] = (counts[t] ?: 0) + 1;
        }
        var out = [];
        for (var t in counts) arrayAppend(out, { tag: t, count: counts[t] });
        arraySort(out, function(a, b) { return a.count == b.count ? compareNoCase(a.tag, b.tag) : (a.count > b.count ? -1 : 1); });
        return out;
    }

    public array function tagsOf(required struct media) {
        var t = variables.app.util.fromJson(arguments.media.tags ?: "", []);
        return isArray(t) ? t : variables.app.util.splitList(t);
    }

    /** What an AI writer needs to pick pictures: id, what is in it, tags. */
    public array function catalog(numeric limit = 80) {
        var out = [];
        for (var m in variables.app.db.rows("SELECT id, title, alt, description, tags FROM {media} WHERE mime LIKE 'image/%' ORDER BY created_at DESC LIMIT :n",
            { n: { value: arguments.limit, cfsqltype: "integer" } })) {
            arrayAppend(out, { id: m.id, alt: m.alt, description: variables.app.util.truncateChars(m.description, 200), tags: tagsOf(m) });
        }
        return out;
    }

    // ---------------------------------------------------------------- uploading

    public boolean function isWritable() {
        try {
            var dir = variables.app.path("uploads");
            if (!directoryExists(dir)) directoryCreate(dir);
            // A name of its own, so uploads at the same moment don't delete each other's check.
            var probe = dir & "/.dp-write-check-" & replace(createUUID(), "-", "", "all");
            fileWrite(probe, "ok");
            fileDelete(probe);
            return true;
        } catch (any e) {
            return false;
        }
    }

    public string function notWritableHelp() {
        return "DotCF does not let this site write its uploads folder. In the DotCF administrator open Sites, this site, Security, "
            & "and under Writable add the folder ""uploads"" (switched on). Nothing else in the site needs to be writable.";
    }

    /** Takes every file of the request's upload; returns [{id} or {error, name}]. opts as importFile() (name, metaFrom). */
    public array function receiveUploads(numeric userId = 0, struct opts = {}) {
        var results = [];
        var temp = getTempDirectory();
        var uploaded = fileUploadAll(temp, "", "makeUnique");
        for (var u in uploaded) {
            var path = u.serverDirectory & "/" & u.serverFile;
            try {
                arrayAppend(results, { id: importFile(path, u.clientFile, arguments.userId, arguments.opts), name: u.clientFile });
            } catch (any e) {
                arrayAppend(results, { error: e.message, name: u.clientFile });
            } finally {
                if (fileExists(path)) fileDelete(path);
            }
        }
        return results;
    }

    /**
     * Adds a file (a full path, usually in the temp folder) to the library; returns its id. opts (for imports): date (the
     * upload's date and folder), title, alt, caption, description, describe (false: no AI description), maxMb,
     * name (the file name to use, made unique: see uniqueStem()), metaFrom (the id of an image whose title, alt text,
     * caption, description and tags the new one gets, also written into its files; no AI description then).
     */
    public numeric function importFile(required string sourcePath, required string originalName, numeric userId = 0, struct opts = {}) {
        var o = duplicate(arguments.opts);
        var from = val(o.metaFrom ?: 0) > 0 ? get(val(o.metaFrom)) : javacast("null", "");
        if (!isNull(local.from)) o.describe = false;
        var id = storeFile(prepareFile(arguments.sourcePath, arguments.originalName, arguments.userId, o), o);
        if (!isNull(local.from)) {
            copyDetails(id, from.id);
            try { variables.app.ai.embedImageMeta(id); }
            catch (any e) { cflog(file = "dotcfpress", type = "warning", text = "Writing metadata into media #id# failed: #e.message#"); }
        }
        return id;
    }

    /** Gives an item another one's title, alt text, caption, description and tags (and who described them). */
    public void function copyDetails(required numeric toId, required numeric fromId) {
        var src = get(arguments.fromId);
        if (isNull(local.src) || isNull(get(arguments.toId))) return;
        variables.app.db.update("media", arguments.toId, { title: src.title, alt: src.alt, caption: src.caption ?: "",
            description: src.description ?: "", tags: len(src.tags ?: "") ? src.tags : "[]", described_by: src.described_by });
    }

    /**
     * A file name (without extension) no other item uses: the name as given (as a slug), else with -2, -3… added. It
     * looks at every item's files and at the files in the folder (so a leftover file isn't overwritten either); a name
     * taken by one item's sizes (name-640.webp…) counts as taken.
     */
    public string function uniqueStem(required string name, required string dir, numeric exceptId = 0) {
        var base = variables.app.util.slugify(arguments.name, 60);
        var stem = base;
        var n = 2;
        while (stemTaken(stem, arguments.dir, arguments.exceptId)) {
            stem = base & "-" & n;
            n++;
        }
        return stem;
    }

    private boolean function stemTaken(required string stem, required string dir, numeric exceptId = 0) {
        var pattern = "^" & arguments.stem & "(-[0-9]{2,4}|-original)?\.[a-z0-9]+$";
        for (var r in variables.app.db.rows("SELECT file, variants FROM {media} WHERE (file LIKE :p OR variants LIKE :p) AND id <> :x",
            { p: "%/" & arguments.stem & "%", x: { value: arguments.exceptId, cfsqltype: "integer" } })) {
            for (var f in reMatch("[^/""\\]+\.[a-z0-9]+", r.file & " " & (r.variants ?: ""))) if (reFind(pattern, f)) return true;
        }
        if (directoryExists(arguments.dir)) {
            for (var f in directoryList(arguments.dir, false, "name")) if (reFind(pattern, lCase(f))) return true;
        }
        return false;
    }

    /**
     * The slow half of importFile(): checks the file and writes its encoded copies to the uploads folder, returning the
     * row storeFile() saves. It touches no database, so an import can run several at once in threads.
     */
    public struct function prepareFile(required string sourcePath, required string originalName, numeric userId = 0, struct opts = {}) {
        var app = variables.app;
        var ext = lCase(listLast(arguments.originalName, "."));
        if (ext == "jpeg") ext = "jpg";
        if (!listFind(variables.imageTypes & "," & variables.otherTypes, ext))
            throw(type = "DotCFPress.Invalid", message = "#arguments.originalName#: only JPEG, PNG, WebP, GIF, SVG and PDF files can be uploaded");
        var sourceBytes = getFileInfo(arguments.sourcePath).size;
        var maxMb = val(arguments.opts.maxMb ?: app.options.get("media.maxUploadMb", 20));
        if (sourceBytes > maxMb * 1024 * 1024)
            throw(type = "DotCFPress.Invalid", message = "#arguments.originalName# is larger than #maxMb# MB");
        if (!isWritable()) throw(type = "DotCFPress.NotWritable", message = notWritableHelp());

        var when = isDate(arguments.opts.date ?: "") ? parseDateTime(arguments.opts.date) : now();
        var relDir = "uploads/" & year(when) & "/" & numberFormat(month(when), "00");
        var dir = app.path(relDir);
        if (!directoryExists(dir)) {
            // Another upload running at the same time may make it first.
            try { directoryCreate(dir); } catch (any e) { if (!directoryExists(dir)) rethrow; }
        }
        // A name chosen at upload is kept (made unique); otherwise the original name plus a short random part.
        var stem = len(trim(arguments.opts.name ?: "")) ? uniqueStem(reReplace(trim(arguments.opts.name), "\.(jpe?g|png|webp|gif|svg|pdf)$", "", "one"), dir)
            : app.util.slugify(reReplace(arguments.originalName, "\.[^.]+$", ""), 60) & "-" & left(app.util.randomToken(4), 6);

        var row = { file: "", original_name: left(arguments.originalName, 255), mime: "", format: ext, width: 0, height: 0, bytes: 0,
                    source_bytes: sourceBytes, title: len(trim(arguments.opts.title ?: "")) ? left(trim(arguments.opts.title), 255) : humanize(arguments.originalName),
                    alt: trim(arguments.opts.alt ?: ""), caption: trim(arguments.opts.caption ?: ""), description: trim(arguments.opts.description ?: ""),
                    tags: "[]", described_by: "", variants: "{}", uploader_id: arguments.userId, created_at: app.util.dbDate(when) };

        if (ext == "svg") {
            // A vector: no re-encoding (nothing to gain, and it would lose its sharpness); written again from its safe parts.
            var svg = new core.Svg();
            var clean = svg.sanitize(fileRead(arguments.sourcePath, "utf-8"));
            var size = svg.dimensions(clean);
            var svgTarget = dir & "/" & stem & ".svg";
            fileWrite(svgTarget, clean, "utf-8");
            row.file = relDir & "/" & stem & ".svg";
            row.mime = "image/svg+xml";
            row.width = size.width;
            row.height = size.height;
            row.bytes = getFileInfo(svgTarget).size;
        } else if (listFind("jpg,png,webp", ext) && isImageFile(arguments.sourcePath)) {
            structAppend(row, encodeImage(arguments.sourcePath, ext, dir, relDir, stem), true);
        } else {
            if (ext != "pdf" && !isImageFile(arguments.sourcePath))
                throw(type = "DotCFPress.Invalid", message = "#arguments.originalName# is not an image DotCF can read");
            var target = dir & "/" & stem & "." & ext;
            fileCopy(arguments.sourcePath, target);
            row.file = relDir & "/" & stem & "." & ext;
            row.mime = ext == "pdf" ? "application/pdf" : "image/gif";
            row.bytes = sourceBytes;
            if (ext == "gif") {
                var img = imageRead(target);
                row.width = imageGetWidth(img);
                row.height = imageGetHeight(img);
            }
        }
        row.tags = serializeJSON(internalTags(arguments.originalName, row.width, row.height, row.format));
        return row;
    }

    /** Adds a row from prepareFile() to the library (and has the AI describe it when that is on); returns its id. */
    public numeric function storeFile(required struct row, struct opts = {}) {
        var app = variables.app;
        var id = app.db.insert("media", arguments.row);
        var media = get(id);
        app.hooks.doAction("media_uploaded", { media: media });

        if (left(arguments.row.mime, 6) == "image/" && (arguments.opts.describe ?: true) && app.options.get("media.autoDescribe", true) && app.llm.isConfigured()) {
            try {
                app.ai.describeMedia(id);
            } catch (any e) {
                // The upload stands; describing can be done again from the media library.
                cflog(file = "dotcfpress", type = "warning", text = "Describing media #id# failed: #e.message#");
            }
        }
        return id;
    }

    /** WebP at each width plus one fallback; the smaller of WebP and the fallback at full size is the primary format. */
    private struct function encodeImage(required string sourcePath, required string ext, required string dir, required string relDir, required string stem) {
        var app = variables.app;
        var quality = min(100, max(30, val(app.options.get("media.quality", 80)))) / 100;
        var img = imageRead(arguments.sourcePath);
        var maxWidth = max(320, val(app.options.get("media.maxWidth", 2560)));
        if (imageGetWidth(img) > maxWidth) imageScaleToFit(img, maxWidth, "");
        var w = imageGetWidth(img);
        var h = imageGetHeight(img);

        var widths = [];
        for (var cw in app.options.get("media.widths", [320, 640, 960, 1280, 1920])) if (val(cw) < w && !arrayFind(widths, val(cw))) arrayAppend(widths, val(cw));
        arraySort(widths, "numeric");
        arrayAppend(widths, w);

        var webp = [];
        for (var vw in widths) {
            var copy = vw == w ? img : imageCopy(img, 0, 0, w, h);
            if (vw != w) imageScaleToFit(copy, vw, "");
            var name = arguments.stem & "-" & vw & ".webp";
            imageWrite(copy, arguments.dir & "/" & name, quality, true);
            arrayAppend(webp, { w: imageGetWidth(copy), h: imageGetHeight(copy), file: arguments.relDir & "/" & name,
                                bytes: getFileInfo(arguments.dir & "/" & name).size });
        }

        // The fallback: PNG keeps transparency and sharp edges of graphics; photos are smaller as JPEG.
        var fallbackFormat = app.options.get("media.fallbackFormat", "auto");
        if (fallbackFormat == "auto") fallbackFormat = arguments.ext == "jpg" ? "jpg" : "png";
        var fbWidth = min(w, 1600);
        var fb = fbWidth == w ? img : imageCopy(img, 0, 0, w, h);
        if (fbWidth != w) imageScaleToFit(fb, fbWidth, "");
        var fbName = arguments.stem & "." & fallbackFormat;
        imageWrite(fb, arguments.dir & "/" & fbName, quality, true);
        var fallback = { w: imageGetWidth(fb), h: imageGetHeight(fb), file: arguments.relDir & "/" & fbName,
                         bytes: getFileInfo(arguments.dir & "/" & fbName).size, format: fallbackFormat };

        var largest = webp[arrayLen(webp)];
        var primaryIsWebp = fbWidth < w || largest.bytes <= fallback.bytes;
        if (app.options.get("media.keepOriginal", false)) {
            var orig = arguments.stem & "-original." & arguments.ext;
            fileCopy(arguments.sourcePath, arguments.dir & "/" & orig);
            fallback.original = arguments.relDir & "/" & orig;
        }
        return {
            file: primaryIsWebp ? largest.file : fallback.file,
            mime: primaryIsWebp ? "image/webp" : (fallbackFormat == "jpg" ? "image/jpeg" : "image/png"),
            format: primaryIsWebp ? "webp" : fallbackFormat,
            width: w, height: h,
            bytes: primaryIsWebp ? largest.bytes : fallback.bytes,
            variants: serializeJSON({ webp: webp, fallback: fallback })
        };
    }

    public void function update(required numeric id, required struct input) {
        var data = {};
        for (var f in ["title", "alt", "caption", "description"]) if (structKeyExists(arguments.input, f)) data[f] = trim(arguments.input[f]);
        if (structKeyExists(arguments.input, "tags")) {
            var tags = [];
            for (var t in variables.app.util.splitList(arguments.input.tags)) arrayAppend(tags, lCase(left(t, 60)));
            data.tags = serializeJSON(tags);
        }
        if (structKeyExists(arguments.input, "described_by")) data.described_by = arguments.input.described_by;
        variables.app.db.update("media", arguments.id, data);
    }

    public void function delete(required numeric id) {
        var m = get(arguments.id);
        if (isNull(local.m)) return;
        var files = [m.file];
        if (isStruct(m.variants)) {
            for (var v in m.variants.webp ?: []) arrayAppend(files, v.file);
            if (structKeyExists(m.variants, "fallback")) {
                arrayAppend(files, m.variants.fallback.file);
                if (structKeyExists(m.variants.fallback, "original")) arrayAppend(files, m.variants.fallback.original);
            }
        }
        for (var f in files) {
            var p = variables.app.path(f);
            try { if (len(f) && fileExists(p)) fileDelete(p); } catch (any ignored) {}
        }
        variables.app.db.delete("media", arguments.id);
        variables.app.db.query("UPDATE {posts} SET featured_media_id = 0 WHERE featured_media_id = :id", { id: { value: arguments.id, cfsqltype: "integer" } });
    }

    // ---------------------------------------------------------------- where an item is used, swapping it, renaming it

    /** Every file of an item, relative to the site ("uploads/2026/11/name-640.webp"), the main file first. */
    public array function filesOf(required struct media) {
        var files = [arguments.media.file];
        var v = arguments.media.variants;
        if (isStruct(v)) {
            for (var x in v.webp ?: []) if (!arrayFind(files, x.file)) arrayAppend(files, x.file);
            if (structKeyExists(v, "fallback")) {
                if (!arrayFind(files, v.fallback.file)) arrayAppend(files, v.fallback.file);
                if (len(v.fallback.original ?: "") && !arrayFind(files, v.fallback.original)) arrayAppend(files, v.fallback.original);
            }
        }
        return files;
    }

    /** The name an item's files share, without the folder, the size (-640) and the extension. */
    public string function stemOf(required struct media) {
        var v = arguments.media.variants;
        var hasFallback = isStruct(v) && structKeyExists(v, "fallback");
        var base = reReplaceNoCase(listLast(hasFallback ? v.fallback.file : arguments.media.file, "/"), "\.[a-z0-9]+$", "", "one");
        if (!hasFallback && isStruct(v) && arrayLen(v.webp ?: [])) base = reReplace(base, "-[0-9]{2,4}$", "", "one");
        return base;
    }

    /** How many places use each item: {id: count}, counting pages, posts and projects of every status, and site settings. */
    /** The ids of every item something uses: a page, post, layout, gallery, featured image or setting (whole numbers). */
    public array function usedIds() {
        var seen = {};
        var index = usageIndex();
        for (var id in index) {
            var n = 0;
            for (var p in index[id]) n += index[id][p];
            if (n > 0 && val(id) > 0) seen[int(val(id))] = true;
        }
        for (var s in settingsRefs()) if (val(s.id) > 0) seen[int(val(s.id))] = true;
        return structKeyArray(seen);
    }

    public struct function usageCounts(required array ids) {
        var index = usageIndex();
        var settings = settingsRefs();
        var out = {};
        for (var id in arguments.ids) {
            var n = 0;
            if (structKeyExists(index, id)) for (var p in index[id]) n += index[id][p];
            for (var s in settings) if (s.id == id) n++;
            out[id] = n;
        }
        return out;
    }

    /**
     * Where an item is used: { posts: [{id, title, type, status, count, featured, path}], settings: [{label, link}], total }.
     * count is how many times the page shows it (its HTML or layout, its gallery, its featured image).
     */
    public struct function usage(required numeric id) {
        var app = variables.app;
        var index = usageIndex();
        var hits = index[arguments.id] ?: {};
        var postIds = structKeyArray(hits);
        app.content.preloadPosts(postIds);
        var posts = [];
        var total = 0;
        for (var pid in postIds) {
            var p = app.content.getPost(val(pid));
            if (isNull(local.p)) continue;
            total += hits[pid];
            arrayAppend(posts, { id: p.id, title: len(trim(p.title)) ? p.title : "(no title)", type: p.type, status: p.status, count: hits[pid],
                featured: p.featured_media_id == arguments.id, path: p.status == "published" ? app.router.postPath(p) : "" });
        }
        arraySort(posts, function(a, b) { return compareNoCase(a.title, b.title); });
        var settings = [];
        for (var s in settingsRefs()) if (s.id == arguments.id) { arrayAppend(settings, { label: s.label, link: s.link }); total++; }
        return { posts: posts, settings: settings, total: total };
    }

    /**
     * Puts another image (toId) everywhere one page shows fromId: its HTML or layout (the image, its alt text, size and
     * address), [gallery]/[image] shortcodes, its gallery and featured image. Saved like an edit. Returns {replaced, left}.
     */
    public struct function swapInPost(required numeric postId, required numeric fromId, required numeric toId) {
        var app = variables.app;
        var p = app.content.getPost(arguments.postId);
        var from = get(arguments.fromId);
        var to = get(arguments.toId);
        if (isNull(local.p)) throw(type = "DotCFPress.Invalid", message = "That page no longer exists.");
        if (isNull(local.from) || isNull(local.to)) throw(type = "DotCFPress.Invalid", message = "That image no longer exists.");
        if (left(to.mime, 6) != "image/") throw(type = "DotCFPress.Invalid", message = "Choose an image to put in its place.");
        var byFile = filesIndex();
        var refs = refsInPost(p, byFile);
        var before = refs[from.id] ?: 0;
        if (from.id == to.id || before == 0) return { replaced: 0, left: before };
        var pairs = pathPairs(from, to);
        var input = { id: p.id };
        var layout = app.blocks.parse(p.blocks ?: "");
        if (!isNull(local.layout) && arrayLen(layout.sections)) {
            input.blocks = swapInNode(layout, from, to, pairs);
        } else {
            var html = swapInHtml(p.content ?: "", from, to, pairs);
            if (html != (p.content ?: "")) input.content = html;
        }
        var metaText = p.meta ?: "";
        var meta = app.util.fromJson(metaText, {});
        if (isStruct(meta) && structKeyExists(meta, "gallery")) {
            var gallery = isArray(meta.gallery) ? meta.gallery : app.util.splitList(meta.gallery);
            var changed = false;
            for (var i = 1; i <= arrayLen(gallery); i++) if (val(gallery[i]) == from.id) { gallery[i] = to.id; changed = true; }
            if (changed) { meta.gallery = gallery; metaText = serializeJSON(meta); }
        }
        metaText = mapPaths(metaText, pairs);
        if (metaText != (p.meta ?: "")) input.meta = metaText;
        if (p.featured_media_id == from.id) input.featured_media_id = to.id;
        app.content.save(input);
        structDelete(app.db.cache("posts"), int(p.id));
        forgetUsage();
        var refsAfter = refsInPost(app.content.getPost(p.id), byFile);
        var after = refsAfter[from.id] ?: 0;
        return { replaced: before - after, left: after };
    }

    /**
     * Gives an item's files a new name (made unique, as at upload) in the same folder, and updates every reference: its
     * row, every page's HTML, layout and fields, and site settings. The old addresses redirect (301) to the new ones.
     * Returns {stem, changed, files, posts}.
     */
    public struct function rename(required numeric id, required string name) {
        var app = variables.app;
        var m = get(arguments.id);
        if (isNull(local.m)) throw(type = "DotCFPress.Invalid", message = "That file no longer exists.");
        var oldStem = stemOf(m);
        var wanted = app.util.slugify(reReplaceNoCase(trim(arguments.name), "\.(jpe?g|png|webp|gif|svg|pdf)$", "", "one"), 60);
        if (!len(wanted)) throw(type = "DotCFPress.Invalid", message = "Give the file a name with some letters or numbers.");
        if (wanted == oldStem) return { stem: oldStem, changed: false, files: 0, posts: 0 };
        var dirRel = reReplace(m.file, "[^/]+$", "", "one");
        var stem = uniqueStem(wanted, app.path(dirRel), m.id);
        if (stem == oldStem) return { stem: oldStem, changed: false, files: 0, posts: 0 };

        var pairs = [];
        for (var f in filesOf(m)) {
            var base = listLast(f, "/");
            if (left(base, len(oldStem)) != oldStem || reReplace(f, "[^/]+$", "", "one") != dirRel)
                throw(type = "DotCFPress.Invalid", message = "#base# isn't named like this item's other files, so it can't be renamed safely.");
            arrayAppend(pairs, { from: f, to: dirRel & stem & mid(base, len(oldStem) + 1, len(base)) });
        }
        for (var pc in pairs) if (fileExists(app.path(pc.to))) throw(type = "DotCFPress.Invalid", message = "#listLast(pc.to, '/')# already exists.");

        var moved = [];
        var postsChanged = 0;
        var self = this;
        try {
            for (var pm in pairs) {
                if (fileExists(app.path(pm.from))) {
                    fileMove(app.path(pm.from), app.path(pm.to));
                    arrayAppend(moved, pm);
                }
            }
            var likeRaw = "%" & dirRel & oldStem & "%";
            var likeEsc = "%" & replace(dirRel, "/", "\/", "all") & oldStem & "%";
            postsChanged = app.db.atomic(function() {
                var n = 0;
                var row = app.db.row("SELECT file, variants FROM {media} WHERE id = :id", { id: { value: m.id, cfsqltype: "integer" } });
                app.db.update("media", m.id, { file: self.mapPaths(row.file, pairs), variants: self.mapPaths(row.variants ?: "", pairs) });
                for (var p in app.db.rows("SELECT id, content, blocks, meta FROM {posts} WHERE content LIKE :p OR blocks LIKE :p OR meta LIKE :p OR blocks LIKE :e OR meta LIKE :e",
                    { p: likeRaw, e: likeEsc })) {
                    var data = {};
                    for (var col in ["content", "blocks", "meta"]) {
                        var was = p[col] ?: "";
                        var now = self.mapPaths(was, pairs);
                        if (now != was) data[col] = now;
                    }
                    if (structCount(data)) { app.db.update("posts", p.id, data); n++; }
                }
                for (var o in app.db.rows("SELECT name FROM {options} WHERE value LIKE :p OR value LIKE :e", { p: likeRaw, e: likeEsc })) {
                    var group = app.options.get(o.name, "");
                    if (!isStruct(group) && !isArray(group)) continue;
                    var text = serializeJSON(group);
                    var mapped = self.mapPaths(text, pairs);
                    if (mapped != text) app.options.set(o.name, deserializeJSON(mapped));
                }
                for (var pd in pairs) app.content.addRedirect("/" & pd.from, "/" & pd.to, 301);
                return n;
            });
        } catch (any e) {
            for (var pb in moved) {
                try { fileMove(app.path(pb.to), app.path(pb.from)); } catch (any ignored) {}
            }
            rethrow;
        }
        structDelete(app.db.cache("media"), int(m.id));
        forgetUsage();
        structClear(app.db.cache("posts"));
        return { stem: stem, changed: true, files: arrayLen(pairs), posts: postsChanged };
    }

    /** Text with each pair's "from" path replaced by its "to" path (also as JSON writes it, with \/). */
    public string function mapPaths(required string text, required array pairs) {
        var out = arguments.text;
        if (!len(out) || !findNoCase("uploads", out)) return out;
        for (var pr in arguments.pairs) {
            out = replace(out, pr.from, pr.to, "all");
            out = replace(out, replace(pr.from, "/", "\/", "all"), replace(pr.to, "/", "\/", "all"), "all");
        }
        return out;
    }

    /**
     * {mediaId: {postId: count}} for the whole site. Reading every page takes a moment, so the result is kept (for the
     * application) until a page or the library changes: saved, added or deleted pages and items, a rename or a swap.
     */
    private struct function usageIndex() {
        var cache = variables.app.db.cache("mediaUsage");
        if (structKeyExists(cache, "index")) return cache.index;
        var key = usageKey();
        var shared = application.dpMediaUsage ?: {};
        if (isStruct(shared) && (shared.key ?: "") == key) {
            cache.files = shared.files;
            cache.index = shared.index;
            return cache.index;
        }
        var byFile = filesIndex();
        var index = {};
        for (var p in variables.app.db.rows("SELECT id, content, blocks, meta, featured_media_id FROM {posts}")) {
            var counts = refsInPost(p, byFile);
            for (var id in counts) {
                if (!structKeyExists(index, id)) index[id] = {};
                index[id][p.id] = counts[id];
            }
        }
        cache.index = index;
        application.dpMediaUsage = { key: key, index: index, files: byFile };
        return index;
    }

    private string function usageKey() {
        var p = variables.app.db.row("SELECT COUNT(*) AS n, MAX(id) AS m, MAX(updated_at) AS u FROM {posts}");
        var m = variables.app.db.row("SELECT COUNT(*) AS n, MAX(id) AS m FROM {media}");
        var gen = application.dpMediaUsageGen ?: 0;
        return p.n & "|" & p.m & "|" & p.u & "|" & m.n & "|" & m.m & "|" & gen;
    }

    /** Pages or files changed in a way the counts can't see from dates: they are worked out again. */
    private void function forgetUsage() {
        application.dpMediaUsageGen = (application.dpMediaUsageGen ?: 0) + 1;
        structClear(variables.app.db.cache("mediaUsage"));
    }

    /** {file path: media id} for every file of every item, so an <img> without data-media-id is counted too. */
    private struct function filesIndex() {
        var cache = variables.app.db.cache("mediaUsage");
        if (structKeyExists(cache, "files")) return cache.files;
        var byFile = {};
        for (var r in variables.app.db.rows("SELECT id, file, variants FROM {media}")) {
            r.variants = variables.app.util.fromJson(r.variants, {});
            for (var f in filesOf(r)) byFile[f] = r.id;
        }
        cache.files = byFile;
        return byFile;
    }

    /** {mediaId: count} for one post. A layout makes the post's HTML, so a post with one is read from its layout only. */
    private struct function refsInPost(required struct post, required struct byFile) {
        var counts = {};
        var layout = variables.app.blocks.parse(arguments.post.blocks ?: "");
        if (!isNull(local.layout) && arrayLen(layout.sections)) refsInNode(layout, counts, arguments.byFile);
        else refsInHtml(arguments.post.content ?: "", counts, arguments.byFile);
        var meta = variables.app.util.fromJson(arguments.post.meta ?: "", {});
        if (isStruct(meta) && structKeyExists(meta, "gallery")) {
            for (var g in (isArray(meta.gallery) ? meta.gallery : variables.app.util.splitList(meta.gallery))) bump(counts, g);
        }
        bump(counts, arguments.post.featured_media_id ?: 0);
        return counts;
    }

    private void function refsInNode(required any node, required struct counts, required struct byFile) {
        if (isStruct(arguments.node)) {
            for (var k in arguments.node) {
                if (!structKeyExists(arguments.node, k) || isNull(arguments.node[k])) continue;
                var v = arguments.node[k];
                if (listFindNoCase("mediaId,bgImage,imageId", k) && isSimpleValue(v)) bump(arguments.counts, v);
                else if (k == "mediaIds") { for (var i in idList(v)) bump(arguments.counts, i); }
                else if (isSimpleValue(v)) { if (findNoCase("<img", v) || findNoCase("[gallery", v) || findNoCase("[image", v)) refsInHtml(v, arguments.counts, arguments.byFile); }
                else refsInNode(v, arguments.counts, arguments.byFile);
            }
        } else if (isArray(arguments.node)) {
            for (var x in arguments.node) if (!isNull(local.x)) refsInNode(x, arguments.counts, arguments.byFile);
        }
    }

    private void function refsInHtml(required string html, required struct counts, required struct byFile) {
        for (var tag in reMatchNoCase("<img\b[^>]*>", arguments.html)) {
            if (reFindNoCase("\bdata-media-id=""\d+""", tag)) bump(arguments.counts, reReplaceNoCase(tag, "^[\s\S]*\bdata-media-id=""(\d+)""[\s\S]*$", "\1"));
            else if (reFindNoCase("\bsrc=""", tag)) {
                var src = reReplaceNoCase(reReplaceNoCase(tag, "^[\s\S]*\bsrc=""([^""]*)""[\s\S]*$", "\1"), "^(https?://[^/]+)?/+", "");
                src = listFirst(src, "?##");
                if (len(src) && structKeyExists(arguments.byFile, src)) bump(arguments.counts, arguments.byFile[src]);
            }
        }
        for (var sc in reMatchNoCase("\[(gallery|image)\b[^\]]*\]", arguments.html)) {
            for (var i in idList(shortcodeIds(sc))) bump(arguments.counts, i);
        }
    }

    /** The ids="4,5" of a [gallery] or id="4" of an [image] shortcode. */
    private string function shortcodeIds(required string sc) {
        if (!reFindNoCase("\bids?=""[^""]*""", arguments.sc)) return "";
        return reReplaceNoCase(arguments.sc, "^[\s\S]*\bids?=""([^""]*)""[\s\S]*$", "\1");
    }

    private array function idList(required any v) {
        if (isArray(arguments.v)) return arguments.v;
        return isSimpleValue(arguments.v) ? listToArray(arguments.v, ", ") : [];
    }

    private void function bump(required struct counts, required any id) {
        var n = isSimpleValue(arguments.id) ? int(val(arguments.id)) : 0;
        if (n > 0) arguments.counts[n] = (arguments.counts[n] ?: 0) + 1;
    }

    /** Images chosen in Settings and in themes' settings: [{id, label, link}]. */
    private array function settingsRefs() {
        var cache = variables.app.db.cache("mediaUsage");
        if (structKeyExists(cache, "settings")) return cache.settings;
        var o = variables.app.options;
        var out = [
            { id: val(o.get("site.logoMediaId", 0)), label: "Site logo (Settings, General)", link: "settings.cfm" },
            { id: val(o.get("site.iconMediaId", 0)), label: "Site icon (Settings, General)", link: "settings.cfm" },
            { id: val(o.get("seo.organizationLogoMediaId", 0)), label: "Logo for search engines (Settings, SEO)", link: "settings.cfm" },
            { id: val(o.get("seo.defaultImageMediaId", 0)), label: "Default share image (Settings, SEO)", link: "settings.cfm" }
        ];
        var saved = o.get("theme.settings", {});
        if (isStruct(saved)) {
            for (var slug in saved) {
                if (!isStruct(saved[slug])) continue;
                var info = {};
                try { info = variables.app.themes.info(slug); } catch (any e) { continue; }
                for (var s in info.settings ?: []) {
                    var themeName = info.name ?: slug;
                    if ((s.type ?: "") == "media" && isSimpleValue(saved[slug][s.id] ?: 0) && val(saved[slug][s.id] ?: 0) > 0)
                        arrayAppend(out, { id: val(saved[slug][s.id]), label: s.label & " (theme " & themeName & ")", link: "appearance.cfm" });
                }
            }
        }
        cache.settings = arrayFilter(out, function(x) { return x.id > 0; });
        return cache.settings;
    }

    /** Which file of `to` takes the place of each file of `from`: the nearest width, fallback for fallback. */
    private array function pathPairs(required struct from, required struct to) {
        var pairs = [];
        var tv = arguments.to.variants;
        var tWebp = isStruct(tv) ? (tv.webp ?: []) : [];
        var tFallback = isStruct(tv) && structKeyExists(tv, "fallback") ? tv.fallback.file : arguments.to.file;
        var fv = arguments.from.variants;
        var done = [];
        if (isStruct(fv)) {
            for (var x in fv.webp ?: []) {
                var pick = arguments.to.file;
                if (arrayLen(tWebp)) {
                    pick = tWebp[arrayLen(tWebp)].file;
                    for (var y in tWebp) if (y.w >= x.w) { pick = y.file; break; }
                }
                arrayAppend(pairs, { from: x.file, to: pick });
                arrayAppend(done, x.file);
            }
            if (structKeyExists(fv, "fallback")) {
                arrayAppend(pairs, { from: fv.fallback.file, to: tFallback });
                arrayAppend(done, fv.fallback.file);
                if (len(fv.fallback.original ?: "")) { arrayAppend(pairs, { from: fv.fallback.original, to: tFallback }); arrayAppend(done, fv.fallback.original); }
            }
        }
        if (!arrayFind(done, arguments.from.file)) arrayAppend(pairs, { from: arguments.from.file, to: arguments.to.file });
        return pairs;
    }

    /** A layout (or part of one) with `to` in place of `from`; returns it (arrays may be copies when passed, so always reassign). */
    private any function swapInNode(required any node, required struct from, required struct to, required array pairs) {
        var n = arguments.node;
        if (isStruct(n)) {
            var hit = false;
            for (var k in ["mediaId", "bgImage", "imageId"]) {
                if (structKeyExists(n, k) && isSimpleValue(n[k]) && val(n[k]) == arguments.from.id) {
                    n[k] = arguments.to.id;
                    if (k == "mediaId") hit = true;
                }
            }
            if (hit) {
                if (structKeyExists(n, "mediaIdSrc")) n.mediaIdSrc = fileUrl(arguments.to, 320);
                if (structKeyExists(n, "alt")) n.alt = arguments.to.alt;
            }
            if (structKeyExists(n, "mediaIds") && !isNull(n.mediaIds)) {
                var ids = n.mediaIds;
                if (isArray(ids)) {
                    for (var i = 1; i <= arrayLen(ids); i++) if (arrayIsDefined(ids, i) && isSimpleValue(ids[i]) && val(ids[i]) == arguments.from.id) ids[i] = arguments.to.id;
                    n.mediaIds = ids;
                } else if (isSimpleValue(ids)) n.mediaIds = swapIdList(ids, arguments.from.id, arguments.to.id);
            }
            for (var k2 in structKeyArray(n)) {
                if (!structKeyExists(n, k2) || isNull(n[k2]) || listFindNoCase("mediaId,bgImage,imageId,mediaIds,mediaIdSrc,alt", k2)) continue;
                n[k2] = swapInValue(n[k2], arguments.from, arguments.to, arguments.pairs);
            }
        } else if (isArray(n)) {
            for (var j = 1; j <= arrayLen(n); j++) if (arrayIsDefined(n, j)) n[j] = swapInValue(n[j], arguments.from, arguments.to, arguments.pairs);
        }
        return n;
    }

    private any function swapInValue(required any v, required struct from, required struct to, required array pairs) {
        if (!isSimpleValue(arguments.v)) return swapInNode(arguments.v, arguments.from, arguments.to, arguments.pairs);
        if (findNoCase("<img", arguments.v) || findNoCase("[gallery", arguments.v) || findNoCase("[image", arguments.v) || findNoCase("uploads", arguments.v)) {
            var nv = swapInHtml(arguments.v, arguments.from, arguments.to, arguments.pairs);
            if (nv != arguments.v) return nv;
        }
        return arguments.v;
    }

    private string function swapInHtml(required string html, required struct from, required struct to, required array pairs) {
        var out = arguments.html;
        for (var tag in reMatchNoCase("<img\b[^>]*\bdata-media-id=""#arguments.from.id#""[^>]*>", out)) out = replace(out, tag, swapImgTag(tag, arguments.to), "all");
        for (var sc in reMatchNoCase("\[(gallery|image)\b[^\]]*\]", out)) {
            var ids = shortcodeIds(sc);
            if (!len(ids)) continue;
            var swapped = swapIdList(ids, arguments.from.id, arguments.to.id);
            if (swapped != ids) out = replace(out, sc, replace(sc, '"' & ids & '"', '"' & swapped & '"', "one"), "all");
        }
        return mapPaths(out, arguments.pairs);
    }

    /** An editor <img> showing another item: its id, address, alt text and size (the page makes the <picture> from the id). */
    private string function swapImgTag(required string tag, required struct to) {
        var t = reReplaceNoCase(arguments.tag, "\sdata-media-id=""\d+""", " data-media-id=""#arguments.to.id#""", "one");
        t = reReplaceNoCase(t, "\s(srcset|sizes)=""[^""]*""", "", "all");
        t = setAttr(t, "src", fileUrl(arguments.to));
        t = setAttr(t, "alt", arguments.to.alt);
        if (arguments.to.width > 0) {
            t = setAttr(t, "width", arguments.to.width);
            t = setAttr(t, "height", arguments.to.height);
        } else {
            t = reReplaceNoCase(t, "\s(width|height)=""[^""]*""", "", "all");
        }
        return t;
    }

    private string function setAttr(required string tag, required string name, required string value) {
        var attr = ' #arguments.name#="#variables.app.util.attr(arguments.value)#"';
        var hits = reMatchNoCase("\s#arguments.name#=""[^""]*""", arguments.tag);
        if (arrayLen(hits)) return replace(arguments.tag, hits[1], attr, "one");
        return left(arguments.tag, 4) & attr & mid(arguments.tag, 5, len(arguments.tag));
    }

    private string function swapIdList(required string ids, required numeric fromId, required numeric toId) {
        var parts = listToArray(arguments.ids, ",", true);
        for (var i = 1; i <= arrayLen(parts); i++) if (val(trim(parts[i])) == arguments.fromId) parts[i] = replace(parts[i], trim(parts[i]), arguments.toId, "one");
        return arrayToList(parts, ",");
    }

    // ---------------------------------------------------------------- output

    /** The address of the file, or of the smallest WebP at least minWidth wide. */
    public string function fileUrl(required struct media, numeric minWidth = 0) {
        var v = arguments.media.variants;
        if (isStruct(v) && arrayLen(v.webp ?: [])) {
            if (arguments.minWidth > 0) {
                for (var x in v.webp) if (x.w >= arguments.minWidth) return "/" & x.file;
            }
            return "/" & v.webp[arrayLen(v.webp)].file;
        }
        return "/" & arguments.media.file;
    }

    /** An SVG: sharp at any size, but social networks, app icons and vision models don't read it. */
    public boolean function isVector(required struct media) {
        return (arguments.media.mime ?: "") == "image/svg+xml";
    }

    /** A file every browser and social network reads (Open Graph images): the JPEG/PNG fallback when there is one. */
    public string function shareUrl(required struct media) {
        var v = arguments.media.variants;
        if (isStruct(v) && structKeyExists(v, "fallback")) return "/" & v.fallback.file;
        return "/" & arguments.media.file;
    }

    /**
     * <picture> for an image: WebP srcset and a fallback <img> with width/height. opts: alt, class, sizes, eager
     * (for the largest image at the top of a page: loads first instead of lazily).
     */
    public string function picture(required struct media, struct opts = {}) {
        var util = variables.app.util;
        var m = arguments.media;
        var alt = structKeyExists(arguments.opts, "alt") ? arguments.opts.alt : m.alt;
        var cls = len(arguments.opts.class ?: "") ? ' class="#util.attr(arguments.opts.class)#"' : "";
        var loading = (arguments.opts.eager ?: false) ? ' loading="eager" fetchpriority="high"' : ' loading="lazy"';
        if (left(m.mime, 6) != "image/") return '<a href="/#util.attr(m.file)#">#util.e(len(m.title) ? m.title : m.original_name)#</a>';
        var dims = m.width > 0 ? ' width="#m.width#" height="#m.height#"' : "";
        var v = m.variants;
        if (!isStruct(v) || !arrayLen(v.webp ?: [])) {
            return '<img src="/#util.attr(m.file)#" alt="#util.attr(alt)#"#dims##cls##loading# decoding="async">';
        }
        var sizes = len(arguments.opts.sizes ?: "") ? arguments.opts.sizes : "(min-width: 75rem) 72rem, 100vw";
        var srcset = [];
        for (var x in v.webp) arrayAppend(srcset, "/" & x.file & " " & x.w & "w");
        var fb = v.fallback;
        return '<picture><source type="image/webp" srcset="#util.attr(arrayToList(srcset, ', '))#" sizes="#util.attr(sizes)#">'
            & '<img src="/#util.attr(fb.file)#" alt="#util.attr(alt)#"#dims##cls##loading# decoding="async"></picture>';
    }

    /** <img data-media-id="5"> in content (what the editor inserts) becomes a <picture>, keeping its alt and class. */
    public string function enhanceImages(required string html) {
        if (!findNoCase("data-media-id", arguments.html)) return arguments.html;
        var out = arguments.html;
        preload(idsIn(out));
        for (var tag in reMatchNoCase("<img\b[^>]*\bdata-media-id=""\d+""[^>]*>", out)) {
            var id = val(reReplace(tag, "^[\s\S]*data-media-id=""(\d+)""[\s\S]*$", "\1"));
            var m = get(id);
            if (isNull(local.m)) continue;
            var opts = {};
            if (reFindNoCase("\balt=""", tag)) opts.alt = decodeAttr(reReplaceNoCase(tag, "^[\s\S]*\balt=""([^""]*)""[\s\S]*$", "\1"));
            if (reFindNoCase("\bclass=""", tag)) opts.class = reReplaceNoCase(tag, "^[\s\S]*\bclass=""([^""]*)""[\s\S]*$", "\1");
            if (reFindNoCase("\bdata-sizes=""", tag)) opts.sizes = reReplaceNoCase(tag, "^[\s\S]*\bdata-sizes=""([^""]*)""[\s\S]*$", "\1");
            // The first picture of a page (a hero): loaded at once rather than lazily.
            if (reFindNoCase("\bdata-eager\b", tag)) opts.eager = true;
            out = replace(out, tag, picture(m, opts), "one");
        }
        return out;
    }

    // ---------------------------------------------------------------- tags without AI

    /** Words of the file name, the orientation and the format: enough to find it again until it is described. */
    public array function internalTags(required string name, numeric width = 0, numeric height = 0, string format = "") {
        var tags = [];
        var stop = "img,image,photo,pic,picture,dsc,dscn,dcim,screenshot,copy,final,new,the,and,for,with,of,a,an,jpg,jpeg,png,webp,gif,svg,pdf";
        for (var word in listToArray(reReplace(lCase(reReplace(arguments.name, "\.[^.]+$", "")), "[^a-z]+", " ", "all"), " ")) {
            if (len(word) > 2 && !listFind(stop, word) && !arrayFind(tags, word)) arrayAppend(tags, word);
        }
        if (arguments.width > 0 && arguments.height > 0) {
            var ratio = arguments.width / arguments.height;
            arrayAppend(tags, ratio > 1.2 ? "landscape" : (ratio < 0.83 ? "portrait" : "square"));
        }
        if (arguments.format == "pdf") arrayAppend(tags, "document");
        if (arguments.format == "svg") arrayAppend(tags, "vector");
        return tags;
    }

    private string function humanize(required string name) {
        var t = reReplace(reReplace(arguments.name, "\.[^.]+$", ""), "[-_]+", " ", "all");
        return len(t) ? uCase(left(t, 1)) & mid(t, 2, len(t)) : arguments.name;
    }

    private string function decodeAttr(required string s) {
        return replaceList(arguments.s, "&quot;,&##39;,&amp;,&lt;,&gt;", """,',&,<,>");
    }

}
