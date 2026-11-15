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
            if (!isNull(m)) m.variants = variables.app.util.fromJson(m.variants, {});
            cache[key] = isNull(m) ? false : m;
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

    /** {items, total, pages}; search looks in title, alt, description, tags and the file name. */
    public struct function list(struct opts = {}) {
        var o = { page: 1, perPage: 40, search: "", tag: "", imagesOnly: false };
        structAppend(o, arguments.opts, true);
        var where = [];
        var params = {};
        if (len(trim(o.search))) {
            arrayAppend(where, "(title LIKE :q OR alt LIKE :q OR description LIKE :q OR tags LIKE :q OR original_name LIKE :q)");
            params.q = "%" & trim(o.search) & "%";
        }
        if (len(trim(o.tag))) { arrayAppend(where, "tags LIKE :tag"); params.tag = '%"' & lCase(trim(o.tag)) & '"%'; }
        if (o.imagesOnly) arrayAppend(where, "mime LIKE 'image/%'");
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
        if (!isNull(from)) o.describe = false;
        var id = storeFile(prepareFile(arguments.sourcePath, arguments.originalName, arguments.userId, o), o);
        if (!isNull(from)) {
            copyDetails(id, from.id);
            try { variables.app.ai.embedImageMeta(id); }
            catch (any e) { cflog(file = "dotcfpress", type = "warning", text = "Writing metadata into media #id# failed: #e.message#"); }
        }
        return id;
    }

    /** Gives an item another one's title, alt text, caption, description and tags (and who described them). */
    public void function copyDetails(required numeric toId, required numeric fromId) {
        var src = get(arguments.fromId);
        if (isNull(src) || isNull(get(arguments.toId))) return;
        variables.app.db.update("media", arguments.toId, { title: src.title, alt: src.alt, caption: src.caption ?: "",
            description: src.description ?: "", tags: len(src.tags ?: "") ? src.tags : "[]", described_by: src.described_by });
    }

    /**
     * A file name (without extension) no other item uses: the name as given (as a slug), else with -2, -3… added. It
     * looks at every item's files and at the files in the folder (so a leftover file isn't overwritten either); a name
     * taken by one item's sizes (name-640.webp…) counts as taken.
     */
    public string function uniqueStem(required string name, required string dir) {
        var base = variables.app.util.slugify(arguments.name, 60);
        var stem = base;
        var n = 2;
        while (stemTaken(stem, arguments.dir)) {
            stem = base & "-" & n;
            n++;
        }
        return stem;
    }

    private boolean function stemTaken(required string stem, required string dir) {
        var pattern = "^" & arguments.stem & "(-[0-9]{2,4}|-original)?\.[a-z0-9]+$";
        for (var r in variables.app.db.rows("SELECT file, variants FROM {media} WHERE file LIKE :p OR variants LIKE :p", { p: "%/" & arguments.stem & "%" })) {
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
        if (isNull(m)) return;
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
            if (isNull(m)) continue;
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
