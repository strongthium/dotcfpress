/**
 * Turns WordPress page builder content (WPBakery's [vc_row]/[vc_column] shortcodes, with the Qode/Edge "edgtf_" elements
 * that themes such as Ratio add) into a DotCFPress page builder layout: rows become sections, columns columns, and each
 * element the nearest builder element. What has no equivalent is kept as HTML, and listed in warnings().
 *
 * The importer gives it a context of functions:
 *   media(wpId)        → { id, src, url } of the imported image, or {}
 *   mediaByUrl(url)    → the same for an image address
 *   link(url)          → the address as the new site has it (site links made relative, uploads pointed at the library)
 *   html(html)         → HTML with its links and images rewritten the same way
 *   slider(alias)      → the builder slider's settings for a Slider Revolution slider, or {}
 *   form(wpId)         → the slug of the imported form, or ""
 *   term(taxonomy, value) → the slug of the imported term for a WordPress slug or name, or ""
 */
component {

    variables.enclosing = "vc_row,vc_column,vc_row_inner,vc_column_inner,vc_section,vc_column_text,vc_raw_html,vc_raw_js,vc_message,vc_toggle,vc_tta_tabs,vc_tta_accordion,vc_tta_section,edgtf_call_to_action,edgtf_elements_holder,edgtf_elements_holder_item,edgtf_accordion,edgtf_accordion_tab,edgtf_tabs,edgtf_tab,edgtf_message,edgtf_blockquote";

    public any function init(required struct ctx) {
        variables.ctx = arguments.ctx;
        variables.notes = [];
        return this;
    }

    public array function warnings() { return variables.notes; }

    /** True when the content was laid out with the page builder. */
    public boolean function isBakery(required string content) {
        return reFind("\[(vc_row|vc_column|vc_section)[\s\]]", arguments.content) > 0;
    }

    /** The builder layout of WordPress content. */
    public struct function convert(required string content) {
        var nodes = parse(arguments.content);
        var sections = [];
        var loose = [];
        // (Arrays are passed by value: helpers return what they add rather than changing their arguments.)
        for (var n in nodes) {
            if (n.tag == "vc_row" || n.tag == "vc_section" || n.tag == "vc_column") {
                for (var ls in looseSection(loose)) arrayAppend(sections, ls);
                loose = [];
                // A column left outside any row: a row of its own.
                var rows = n.tag == "vc_section" ? sectionOf(n) : rowSections(n.tag == "vc_column" ? { tag: "vc_row", attrs: {}, children: [n] } : n, false);
                for (var s in rows) arrayAppend(sections, s);
            } else {
                arrayAppend(loose, n);
            }
        }
        for (var ls2 in looseSection(loose)) arrayAppend(sections, ls2);
        return { version: 1, sections: sections };
    }

    /** Content outside the builder's rows, as a section ([] when there is none). */
    private array function looseSection(required array loose) {
        if (!arrayLen(arguments.loose)) return [];
        var els = elementsOf(arguments.loose, {});
        return arrayLen(els) ? [newSection({}, [newColumn(12, els, {})])] : [];
    }

    // ---------------------------------------------------------------- shortcodes to a tree

    /** [{tag, attrs, children, raw}]; text between shortcodes is {tag: "text", raw}. */
    public array function parse(required string content) {
        var state = { s: arguments.content, pos: 1 };
        return parseUntil(state, "");
    }

    private array function parseUntil(required struct state, required string closing) {
        var out = [];
        var s = arguments.state.s;
        var n = len(s);
        while (arguments.state.pos <= n) {
            var m = reFind("\[(/?)([a-zA-Z][a-zA-Z0-9_-]*)((?:[^\]""']|""[^""]*""|'[^']*')*)\]", s, arguments.state.pos, true);
            if (m.pos[1] == 0) {
                out = addText(out, mid(s, arguments.state.pos, n - arguments.state.pos + 1));
                arguments.state.pos = n + 1;
                break;
            }
            if (m.pos[1] > arguments.state.pos) out = addText(out, mid(s, arguments.state.pos, m.pos[1] - arguments.state.pos));
            var isClose = m.len[2] > 0;
            var tag = lCase(mid(s, m.pos[3], m.len[3]));
            arguments.state.pos = m.pos[1] + m.len[1];
            if (isClose) {
                if (tag == arguments.closing) return out;
                continue; // a stray closing tag
            }
            var node = { tag: tag, attrs: attrs(m.len[4] > 0 ? mid(s, m.pos[4], m.len[4]) : ""), children: [], raw: "" };
            var self = right(trim(m.len[4] > 0 ? mid(s, m.pos[4], m.len[4]) : ""), 1) == "/";
            if (!self && (listFind(variables.enclosing, tag) || find("[/" & tag & "]", s, arguments.state.pos))) {
                var start = arguments.state.pos;
                if (listFind("vc_column_text,vc_raw_html,vc_raw_js,edgtf_call_to_action,vc_message,edgtf_message,edgtf_blockquote", tag)) {
                    // Content kept as written (HTML, or encoded HTML): up to the closing tag.
                    var endAt = find("[/" & tag & "]", s, start);
                    if (!endAt) endAt = n + 1;
                    node.raw = mid(s, start, endAt - start);
                    arguments.state.pos = endAt + len("[/" & tag & "]");
                } else {
                    node.children = parseUntil(arguments.state, tag);
                }
            }
            arrayAppend(out, node);
        }
        return out;
    }

    private array function addText(required array out, required string text) {
        var o = arguments.out;
        if (len(trim(reReplace(arguments.text, "<p>\s*</p>|&nbsp;", "", "all")))) arrayAppend(o, { tag: "##text", attrs: {}, children: [], raw: arguments.text });
        return o;
    }

    /** Shortcode attributes: name="value", name='value' or name=value. */
    public struct function attrs(required string text) {
        var out = [:];
        var pos = 1;
        var s = arguments.text;
        while (true) {
            var m = reFind("([a-zA-Z0-9_-]+)\s*=\s*(""([^""]*)""|'([^']*)'|([^\s""']+))", s, pos, true);
            if (m.pos[1] == 0) break;
            var k = lCase(mid(s, m.pos[2], m.len[2]));
            var v = m.pos[4] > 0 ? mid(s, m.pos[4], m.len[4]) : (m.pos[5] > 0 ? mid(s, m.pos[5], m.len[5]) : (m.pos[6] > 0 ? mid(s, m.pos[6], m.len[6]) : ""));
            // WPBakery writes quotes inside attributes as `` and some characters as entities.
            out[k] = replaceList(v, "``,&quot;,&##039;,&##8217;", chr(34) & "," & chr(34) & ",',’");
            pos = m.pos[1] + m.len[1];
        }
        return out;
    }

    // ---------------------------------------------------------------- rows and columns

    /** A row as one or more sections: inner rows and element holders inside a single column become sections of their own. */
    private array function rowSections(required struct row, required boolean inner) {
        var a = arguments.row.attrs;
        if ((a.disable_element ?: "") == "yes") return [];
        var settings = rowSettings(a, arguments.inner);
        var columns = arrayFilter(arguments.row.children, function(c) { return c.tag == "vc_column" || c.tag == "vc_column_inner"; });
        // Content written straight into the row (no column): one column.
        if (!arrayLen(columns)) columns = [{ tag: "vc_column", attrs: {}, children: arguments.row.children, raw: "" }];

        var nested = false;
        for (var c in columns) for (var x in c.children) if (listFind("vc_row_inner,edgtf_elements_holder", x.tag)) nested = true;

        if (nested && arrayLen(columns) == 1) {
            var out = [];
            var run = [];
            var colSettings = columnSettings(columns[1].attrs);
            for (var x2 in columns[1].children) {
                if (listFind("vc_row_inner,edgtf_elements_holder", x2.tag)) {
                    if (arrayLen(run)) { arrayAppend(out, sectionFromRun(run, settings, colSettings)); run = []; }
                    var parts = x2.tag == "vc_row_inner" ? rowSections(x2, true) : [holderSection(x2, settings)];
                    for (var p in parts) {
                        // The row's background goes on with the sections inside it, unless they have their own.
                        if (!len(p.settings.background ?: "") && !val(p.settings.bgImage ?: 0) && len(settings.background ?: "") && !(p.settings.box ?: false)) p.settings.background = settings.background;
                        if (!len(p.settings.align ?: "") && len(settings.align ?: "")) p.settings.align = settings.align;
                        arrayAppend(out, p);
                    }
                } else arrayAppend(run, x2);
            }
            if (arrayLen(run)) arrayAppend(out, sectionFromRun(run, settings, colSettings));
            // Only the first part keeps the row's own spacing above, the last its spacing below; the box stays with the inner row.
            return arrayFilter(out, function(s) { return arrayLen(s.columns) > 0; });
        }

        var cols = [];
        for (var c2 in columns) {
            var spanOf = spanOfColumn(c2.attrs, arrayLen(columns));
            var kids = [];
            for (var y in c2.children) {
                if (listFind("vc_row_inner,edgtf_elements_holder", y.tag)) {
                    // A row inside one of several columns: its columns' content, one after the other.
                    for (var ic in y.children) for (var iy in ic.children) arrayAppend(kids, iy);
                } else arrayAppend(kids, y);
            }
            var els = elementsOf(kids, settings);
            if (!arrayLen(els) && spanOf == 12) continue;
            arrayAppend(cols, newColumn(spanOf, els, columnSettings(c2.attrs)));
        }
        if (!arrayLen(cols)) return [];
        cols = hoistBackground(settings, cols, a);
        return [newSection(settings, cols)];
    }

    /** Rows that span the window in the theme: portfolio grids go edge to edge, other content keeps a wide column. */
    private struct function finishSettings(required struct s, required array cols) {
        // Sliders and portfolio grids across the whole window; text beside them keeps a wide column.
        var wide = false;
        var other = false;
        for (var c in arguments.cols) for (var e in c.elements) {
            if (e.type == "slider" || (e.type == "portfolio" && (arguments.s._fluid ?: false))) wide = true;
            else if (!listFind("spacer,divider", e.type)) other = true;
        }
        if (wide && !other && arrayLen(arguments.cols) == 1) arguments.s.width = "edge";
        structDelete(arguments.s, "_fluid");
        return arguments.s;
    }

    private struct function sectionFromRun(required array run, required struct settings, required struct colSettings) {
        var s = duplicate(arguments.settings);
        s.overlap = "none";
        s.box = false;
        var els = elementsOf(arguments.run, s);
        if (!arrayLen(els)) return newSection(s, []);
        var cols = [newColumn(12, els, arguments.colSettings)];
        cols = hoistBackground(s, cols, {});
        return newSection(s, cols);
    }

    /** A single element with a background picture (a banner made of HTML) gives its picture to the section. */
    private array function hoistBackground(required struct settings, required array cols, required struct rowAttrs) {
        var cs = arguments.cols;
        var single = arrayLen(cs) == 1 && arrayLen(cs[1].elements) == 1;
        for (var ci = 1; ci <= arrayLen(cs); ci++) {
            for (var ei = 1; ei <= arrayLen(cs[ci].elements); ei++) {
                if (!structKeyExists(cs[ci].elements[ei], "_bg")) continue;
                var bg = cs[ci].elements[ei]._bg;
                if (single && !val(arguments.settings.bgImage ?: 0)) {
                    arguments.settings.bgImage = bg.id;
                    arguments.settings.bgImageSrc = bg.url;
                    arguments.settings.overlay = 0;
                    arguments.settings.padding = "none";
                    if ((arguments.settings._fluid ?: false) || arguments.settings.width == "full") arguments.settings.width = "edge";
                } else if (!val(cs[ci].settings.bgImage ?: 0)) {
                    // Elsewhere an element's picture goes behind its column.
                    cs[ci].settings.bgImage = bg.id;
                    cs[ci].settings.bgImageSrc = bg.url;
                    cs[ci].settings.overlay = 0;
                }
                structDelete(cs[ci].elements[ei], "_bg");
            }
        }
        return cs;
    }

    /** An element holder: boxes side by side, each with its own picture, frame and padding. */
    private struct function holderSection(required struct holder, required struct rowSettings) {
        var a = arguments.holder.attrs;
        var words = { "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6 };
        var n = words[listFirst(a.number_of_columns ?: "two-columns", "-")] ?: 2;
        var cols = [];
        for (var it in arguments.holder.children) {
            if (it.tag != "edgtf_elements_holder_item") continue;
            var ia = it.attrs;
            var cs = { valign: "center", padding: "l" };
            var bg = variables.ctx.media(val(ia.background_image ?: 0));
            if (!structIsEmpty(bg)) { cs.bgImage = bg.id; cs.bgImageSrc = bg.url; cs.overlay = 0; cs.zoom = (ia.animate_image ?: "") == "yes"; }
            if (isColor(ia.background_color ?: "")) cs.background = ia.background_color;
            if ((ia.inside_border ?: "") == "yes") cs.frame = isColor(ia.inside_border_color ?: "") ? ia.inside_border_color : "##ffffff";
            if (listFind("left,center,right", ia.horizontal_aligment ?: "")) cs.align = ia.horizontal_aligment;
            if (len(ia.item_padding ?: "")) cs.padding = "xl";
            arrayAppend(cols, newColumn(max(1, int(12 / max(1, n))), elementsOf(it.children, {}), cs));
        }
        var s = { width: arguments.rowSettings.width == "normal" ? "normal" : "edge", padding: "none", gap: "none", stack: "tablet" };
        return newSection(s, cols);
    }

    /** A WPBakery section (a group of rows): its rows, each as sections. */
    private array function sectionOf(required struct node) {
        var out = [];
        for (var r in arguments.node.children) if (r.tag == "vc_row") for (var s in rowSections(r, false)) arrayAppend(out, s);
        return out;
    }

    private struct function rowSettings(required struct a, required boolean inner) {
        // Rows span the window in the theme unless they say "grid".
        var grid = (arguments.a.content_width ?: "") == "grid" || arguments.inner;
        var s = { width: grid ? "normal" : "wide", padding: "s", _fluid: !grid };
        var css = cssOf(arguments.a.css ?: "");
        if (len(css.background)) s.background = css.background;
        if (!structIsEmpty(css.image)) { s.bgImage = css.image.id; s.bgImageSrc = css.image.url; s.overlay = 0; }
        if (len(arguments.a.parallax_background_image ?: "") || len(arguments.a.background_image ?: "")) {
            var pi = variables.ctx.media(val(arguments.a.parallax_background_image ?: arguments.a.background_image));
            if (!structIsEmpty(pi)) { s.bgImage = pi.id; s.bgImageSrc = pi.url; s.overlay = 0; }
        }
        if ((arguments.a.background_gradient ?: "") == "yes" && isColor(arguments.a.gradient_first_color ?: "")) {
            s.background = arguments.a.gradient_first_color;
            if (isColor(arguments.a.gradient_second_color ?: "")) { s.background2 = arguments.a.gradient_second_color; s.angle = 90; }
        }
        if (isColor(arguments.a.background_color ?: "")) s.background = arguments.a.background_color;
        if ((arguments.a.row_type ?: "") == "parallax" && val(s.bgImage ?: 0)) s.parallax = true;
        if (len(s.background ?: "") || val(s.bgImage ?: 0)) s.width = arguments.inner ? "normal" : "full";
        s.padding = paddingOf(css.paddingTop, css.paddingBottom, len(s.background ?: "") || val(s.bgImage ?: 0));
        if ((arguments.a.enable_row_overlap ?: "") == "yes") s.overlap = "l";
        if ((arguments.a.use_row_box ?: "") == "yes") { s.box = true; if (s.padding == "none" || s.padding == "s") s.padding = "l"; }
        if (listFind("center,right", arguments.a.content_aligment ?: (arguments.a.content_alignment ?: ""))) s.align = arguments.a.content_aligment ?: arguments.a.content_alignment;
        if (len(arguments.a.el_id ?: "")) s.anchor = arguments.a.el_id;
        if (len(arguments.a.el_class ?: "")) s.class = arguments.a.el_class;
        if (findNoCase("vc_hidden-xs", arguments.a.offset ?: "")) s.hideMobile = true;
        return s;
    }

    private string function paddingOf(any top, any bottom, required boolean filled) {
        var t = max(val(arguments.top), val(arguments.bottom));
        if (!len(arguments.top & arguments.bottom)) return arguments.filled ? "m" : "none";
        if (t <= 4) return "none";
        if (t < 40) return "s";
        if (t < 80) return "m";
        if (t < 120) return "l";
        return "xl";
    }

    private struct function columnSettings(required struct a) {
        var s = {};
        var css = cssOf(arguments.a.css ?: "");
        if (len(css.background)) s.background = css.background;
        if (!structIsEmpty(css.image)) { s.bgImage = css.image.id; s.bgImageSrc = css.image.url; s.overlay = 0; }
        if (len(arguments.a.el_class ?: "")) s.class = arguments.a.el_class;
        return s;
    }

    /** The column's share of the 12-part grid, from width="1/3" or offset="vc_col-lg-4". */
    private numeric function spanOfColumn(required struct a, required numeric count) {
        var lg = reMatch("vc_col-(lg|md)-([0-9]+)", arguments.a.offset ?: "");
        if (arrayLen(lg)) return min(12, max(1, val(listLast(lg[1], "-"))));
        var w = arguments.a.width ?: "";
        if (reFind("^[0-9]+/[0-9]+$", w)) return min(12, max(1, round(12 * val(listFirst(w, "/")) / val(listLast(w, "/")))));
        return 12;
    }

    /** What a WPBakery design option (css=".vc_custom_1{…}") says: background colour and picture, padding. */
    private struct function cssOf(required string css) {
        var out = { background: "", image: {}, paddingTop: "", paddingBottom: "" };
        if (!len(arguments.css)) return out;
        var body = reReplace(arguments.css, "^[^{]*\{([^}]*)\}.*$", "\1");
        for (var decl in listToArray(body, ";")) {
            var prop = lCase(trim(listFirst(decl, ":")));
            var value = trim(reReplaceNoCase(listRest(decl, ":"), "!important", "", "all"));
            switch (prop) {
                case "background-color": if (isColor(value) && !reFind("^rgba\([^)]*,\s*0(\.0+)?\)$", value)) out.background = value; break;
                case "background":
                case "background-image":
                    var u = reMatchNoCase("url\(([^)]+)\)", value);
                    if (arrayLen(u)) {
                        var src = reReplace(mid(u[1], 5, len(u[1]) - 5), "[""']", "", "all");
                        var wpId = val(reReplace(src, "^.*[?&]id=([0-9]+).*$", "\1"));
                        out.image = wpId ? variables.ctx.media(wpId) : {};
                        if (structIsEmpty(out.image)) out.image = variables.ctx.mediaByUrl(reReplace(src, "\?.*$", ""));
                    }
                    if (prop == "background" && isColor(listFirst(value, " "))) out.background = listFirst(value, " ");
                    break;
                case "padding-top": out.paddingTop = value; break;
                case "padding-bottom": out.paddingBottom = value; break;
            }
        }
        return out;
    }

    // ---------------------------------------------------------------- elements

    /** The builder elements for a column's shortcodes; ctx is the section's settings (alignment). */
    private array function elementsOf(required array nodes, required struct rowSettings) {
        var out = [];
        var listItems = [];
        var listOpts = {};
        for (var n in arguments.nodes) {
            if (n.tag == "edgtf_icon_list_item") {
                var a = n.attrs;
                if (!arrayLen(listItems)) listOpts = { color: isColor(a.title_color ?: "") ? a.title_color : "", iconColor: isColor(a.icon_color ?: "") ? a.icon_color : "",
                    size: val(a.title_size ?: 0) >= 20 ? "l" : (val(a.title_size ?: 0) > 0 && val(a.title_size) < 14 ? "s" : "m"), icon: iconOf(a) };
                arrayAppend(listItems, variables.ctx.html(a.title ?: ""));
                continue;
            }
            if (arrayLen(listItems)) { arrayAppend(out, listElement(listItems, listOpts)); listItems = []; }
            for (var e in elementOf(n, arguments.rowSettings)) arrayAppend(out, e);
        }
        if (arrayLen(listItems)) arrayAppend(out, listElement(listItems, listOpts));
        return out;
    }

    private struct function listElement(required array items, required struct o) {
        var s = { items: arguments.items, style: arguments.o.icon == "check" ? "checks" : "icon", size: arguments.o.size };
        if (s.style == "icon") s.icon = arguments.o.icon;
        if (len(arguments.o.color)) s.color = arguments.o.color;
        if (len(arguments.o.iconColor)) s.iconColor = arguments.o.iconColor;
        return newElement("list", s);
    }

    /** A character for an icon font's icon (the builder's lists use characters, not icon fonts). */
    private string function iconOf(required struct a) {
        var name = lCase((a.fe_icon ?: "") & (a.fa_icon ?: "") & (a.ion_icon ?: "") & (a.linea_icon ?: "") & (a.simple_line_icons ?: "") & (a.ico_moon ?: ""));
        if (find("check", name)) return "check";
        if (find("map", name) || find("marker", name) || find("pin", name)) return "⌖";
        if (find("phone", name) || find("mobile", name)) return "☎";
        if (find("mail", name) || find("envelope", name)) return "✉";
        if (find("clock", name) || find("time", name)) return "◷";
        if (find("star", name)) return "★";
        if (find("heart", name)) return "♥";
        return "→";
    }

    private array function elementOf(required struct n, required struct rowSettings) {
        var a = arguments.n.attrs;
        switch (arguments.n.tag) {
            case "##text":
                var t = trim(variables.ctx.html(arguments.n.raw));
                return len(t) ? textElements(t) : [];
            case "vc_column_text":
                return withExtras(textElements(variables.ctx.html(autop(arguments.n.raw))), a);
            case "vc_empty_space":
                var h = a.height ?: "32px";
                var px = findNoCase("em", h) ? val(h) * 16 : val(h);
                return [newElement("spacer", { height: min(300, max(0, len(h) ? px : 32)) })];
            case "vc_separator": case "vc_text_separator":
                return [newElement("divider", { color: isColor(a.color ?: "") ? a.color : "", align: "center" })];
            case "vc_single_image":
                return imageElement(a);
            case "vc_gallery": case "vc_images_carousel": case "edgtf_image_gallery":
                var ids = [];
                for (var gid in listToArray(a.images ?: "")) { var gm = variables.ctx.media(val(gid)); if (!structIsEmpty(gm)) arrayAppend(ids, gm); }
                if (!arrayLen(ids)) return [];
                return [newElement("gallery", { mediaIds: arrayMap(ids, function(x) { return x.id; }), mediaIdsSrc: arrayMap(ids, function(x) { return x.src; }), columns: min(6, max(1, val(a.column_number ?: 3))) })];
            case "vc_raw_html":
                var code = rawHtml(arguments.n.raw);
                // A fixed height (a banner's) becomes a least height, so the text inside still fits on phones.
                code = reReplaceNoCase(code, "(style=""\s*|;\s*)height:", "\1min-height:", "all");
                code = reReplaceNoCase(code, "(min-height:\s*[0-9.]+(px|em|rem|vh))\s*!important", "\1", "all");
                var el = newElement("html", { code: variables.ctx.html(code) });
                if (len(a.el_id ?: "")) el.settings.anchor = a.el_id;
                if (len(a.el_class ?: "")) el.settings.class = a.el_class;
                var css = cssOf(a.css ?: "");
                if (!structIsEmpty(css.image)) el._bg = css.image;
                return [el];
            case "vc_video": case "edgtf_video_button":
                return len(a.link ?: (a.video_link ?: "")) ? [newElement("video", { url: a.link ?: a.video_link, title: a.title ?: "" })] : [];
            case "vc_btn": case "edgtf_button":
                return [buttonElement(a, arguments.rowSettings)];
            case "edgtf_separator":
                var d = { align: listFind("left,right", a.position ?: "") ? a.position : "center", style: listFind("dashed,dotted", a.border_style ?: "") ? a.border_style : "solid", space: "s" };
                if (val(a.width ?: 0)) d.length = val(a.width);
                if (val(a.thickness ?: 0)) d.thickness = val(a.thickness);
                d.color = isColor(a.color ?: "") ? a.color : "##e7bd74";
                return [newElement("divider", d)];
            case "edgtf_call_to_action":
                return [ctaElement(a, arguments.n.raw)];
            case "edgtf_portfolio_list": case "edgtf_portfolio_slider":
                return [portfolioElement(a, arguments.n.tag == "edgtf_portfolio_slider")];
            case "edgtf_blog_list": case "edgtf_blog_slider":
                return [blogElement(a)];
            case "edgtf_testimonials":
                return [newElement("testimonials", { layout: "slider", category: len(a.category ?: "") ? variables.ctx.term("testimonial-category", a.category) : "", count: num(a.number ?: "", 10), columns: 1, autoplay: 7 })];
            case "rev_slider_vc": case "rev_slider":
                var sl = variables.ctx.slider(a.alias ?: "");
                if (structIsEmpty(sl)) { warn("Slider Revolution slider ""#a.alias ?: ''#"" was not found"); return []; }
                return [newElement("slider", sl)];
            case "contact-form-7":
                var slug = variables.ctx.form(val(a.id ?: 0));
                if (!len(slug)) { warn("Contact Form 7 form #a.id ?: ''# was not imported"); return []; }
                return [newElement("form", { slug: slug })];
            case "edgtf_section_subtitle":
                return len(trim(a.text ?: "")) ? [newElement("text", { html: "<p>" & variables.ctx.html(a.text) & "</p>", align: a.text_align ?: "" })] : [];
            case "edgtf_icon":
                // A linked icon (social profiles in widgets): a text link.
                return len(a.link ?: "") ? [newElement("button", { text: iconLabel(a), url: variables.ctx.link(a.link), style: "link", newTab: (a.target ?: "") == "_blank" })] : [];
            case "edgtf_google_map":
                return len(a.address1 ?: "") ? [newElement("map", { address: a.address1, zoom: num(a.zoom ?: "", 14), height: num(a.map_height ?: "", 400) })] : [];
            case "edgtf_counter": case "vc_counter":
                return [newElement("stat", { number: a.digit ?: "", label: a.title ?: (a.text ?: "") })];
            case "edgtf_blockquote":
                return [newElement("quote", { text: variables.ctx.html(len(trim(arguments.n.raw)) ? arguments.n.raw : (a.text ?: "")), style: "large" })];
            case "vc_message": case "edgtf_message":
                return [newElement("message", { style: "info", title: "", text: variables.util().stripHtml(arguments.n.raw) })];
            case "vc_wp_text": case "vc_widget_sidebar":
                return [];
        }
        // Anything else is kept as written, so nothing is lost.
        warn("[#arguments.n.tag#] was kept as HTML");
        var keep = "[" & arguments.n.tag;
        for (var k in a) keep &= " " & k & "=""" & a[k] & """";
        keep &= "]" & (len(arguments.n.raw) ? arguments.n.raw & "[/" & arguments.n.tag & "]" : "");
        return [newElement("html", { code: keep })];
    }

    /** A text block's headings become heading elements; what is between them stays text. */
    private array function textElements(required string html) {
        var out = [];
        var pos = 1;
        var s = arguments.html;
        while (true) {
            var m = reFindNoCase("<h([1-6])(\s[^>]*)?>([\s\S]*?)</h\1\s*>", s, pos, true);
            if (m.pos[1] == 0) break;
            for (var t1 in textElement(mid(s, pos, m.pos[1] - pos))) arrayAppend(out, t1);
            var level = val(mid(s, m.pos[2], 1));
            var tagAttrs = m.len[3] > 0 ? mid(s, m.pos[3], m.len[3]) : "";
            var inner = m.len[4] > 0 ? mid(s, m.pos[4], m.len[4]) : "";
            var hs = { level: level, text: "" };
            var al = reMatchNoCase("text-align:\s*(left|center|right|justify)", tagAttrs);
            if (arrayLen(al)) hs.align = lCase(trim(listLast(al[1], ":")));
            var col = reMatchNoCase("(^|[;""'\s])color:\s*([^;""']+)", tagAttrs);
            if (arrayLen(col) && isColor(trim(listLast(col[1], ":")))) hs.color = trim(listLast(col[1], ":"));
            // A colour around the whole heading becomes the heading's colour.
            var unwrapped = unwrapColor(trim(inner));
            if (len(unwrapped.color)) hs.color = unwrapped.color;
            hs.text = trim(reReplace(unwrapped.html, "<br\s*/?>\s*$", ""));
            if (len(trim(variables.util().stripHtml(hs.text))) || find("<img", hs.text)) {
                if (find("<img", hs.text)) { for (var t2 in textElement(hs.text)) arrayAppend(out, t2); }
                else arrayAppend(out, newElement("heading", hs));
            }
            pos = m.pos[1] + m.len[1];
        }
        for (var t3 in textElement(mid(s, pos, len(s) - pos + 1))) arrayAppend(out, t3);
        return out;
    }

    /** HTML between headings as a text element ([] when it is empty); with images or tables, as HTML. */
    private array function textElement(required string html) {
        var h = trim(arguments.html);
        if (!len(trim(reReplace(h, "<p>\s*(&nbsp;)?\s*</p>|&nbsp;|<br\s*/?>", "", "all")))) return [];
        // Images in text stay in a text block only as HTML (the text element keeps words, lists and links).
        if (reFindNoCase("<(img|table|iframe|div|figure|form|video|script)\b", h)) return [newElement("html", { code: h })];
        var al = reMatchNoCase("<p[^>]*text-align:\s*(left|center|right|justify)", h);
        var s = { html: h };
        // Every paragraph centred: the element is centred.
        if (arrayLen(al) && arrayLen(al) == arrayLen(reMatchNoCase("<p[\s>]", h)) && arrayLen(reMatchNoCase("text-align:\s*center", h)) == arrayLen(al)) s.align = "center";
        return [newElement("text", s)];
    }

    /** {color, html}: the colour of a span that wraps all of the HTML (through strong/b), with that span removed. */
    private struct function unwrapColor(required string html) {
        var h = arguments.html;
        var color = "";
        for (var i = 1; i <= 4; i++) {
            var m = reFindNoCase("^<(span|strong|b|em)(\s[^>]*)?>([\s\S]*)</\1>$", h, 1, true);
            if (m.pos[1] == 0) break;
            var tag = lCase(mid(h, m.pos[2], m.len[2]));
            var inner = mid(h, m.pos[4], m.len[4]);
            // The closing tag must belong to the opening one.
            if (arrayLen(reMatchNoCase("<" & tag & "[\s>]", inner)) != arrayLen(reMatchNoCase("</" & tag & ">", inner))) break;
            if (tag == "span") {
                var st = m.len[3] > 0 ? mid(h, m.pos[3], m.len[3]) : "";
                var c = reMatchNoCase("color:\s*([^;""']+)", st);
                if (arrayLen(c) && !len(color)) color = trim(listLast(c[1], ":"));
                h = trim(inner);
            } else {
                // Keep bold and italic around the text, but look inside for the colour.
                var sub = unwrapColor(trim(inner));
                if (len(sub.color) && !len(color)) color = sub.color;
                return { color: color, html: "<" & tag & ">" & sub.html & "</" & tag & ">" };
            }
        }
        return { color: color, html: h };
    }

    private array function imageElement(required struct a) {
        var m = variables.ctx.media(val(arguments.a.image ?: 0));
        if (structIsEmpty(m)) {
            if (len(arguments.a.custom_src ?: "")) m = variables.ctx.mediaByUrl(arguments.a.custom_src);
            if (structIsEmpty(m)) return [];
        }
        var size = lCase(arguments.a.img_size ?: "full");
        var px = reFind("^[0-9]+x[0-9]+$", size) ? val(listFirst(size, "x")) : 0;
        var sizes = { "large": "l", "medium": "m", "medium_large": "m", "thumbnail": "s", "small": "s" };
        var sz = sizes[size] ?: "full";
        if (px) sz = px >= 700 ? "l" : (px >= 380 ? "m" : "s");
        var s = { mediaId: m.id, mediaIdSrc: m.src, size: sz, align: listFind("left,center,right", arguments.a.alignment ?: "") ? arguments.a.alignment : "left", rounded: false,
                  shadow: findNoCase("shadow", arguments.a.style ?: "") > 0 };
        if ((arguments.a.onclick ?: "") == "custom_link" && len(arguments.a.link ?: "")) { s.link = variables.ctx.link(arguments.a.link); s.newTab = (arguments.a.img_link_target ?: "") == "_blank"; }
        else if (listFind("img_link_large,link_image", arguments.a.onclick ?: "")) s.link = m.full ?: m.url;
        if ((arguments.a.add_caption ?: "") == "yes" && len(m.caption ?: "")) s.caption = m.caption;
        if (len(arguments.a.title ?: "")) s.alt = arguments.a.title;
        return withExtras([newElement("image", s)], arguments.a);
    }

    private struct function buttonElement(required struct a, required struct rowSettings) {
        var link = arguments.a.link ?: "";
        if (left(link, 4) == "url:") link = urlDecode(listFirst(mid(link, 5, len(link)), "|"));
        var size = lCase(arguments.a.size ?: "");
        var s = { text: variables.ctx.html(arguments.a.text ?: (arguments.a.title ?: "")), url: variables.ctx.link(link),
                  style: findNoCase("outline", arguments.a.type ?: (arguments.a.style ?: "")) ? "outline" : "primary",
                  size: find("large", size) || find("huge", size) || size == "lg" ? "l" : (find("small", size) || size == "sm" ? "s" : "m"),
                  newTab: (arguments.a.target ?: "") == "_blank" };
        if (find("full-width", size) || (arguments.a.button_block ?: "") == "true") s.align = "stretch";
        if (isColor(arguments.a.background_color ?: "")) s.background = arguments.a.background_color;
        if (isColor(arguments.a.color ?: "")) s.textColor = arguments.a.color;
        return newElement("button", s);
    }

    private struct function ctaElement(required struct a, required string raw) {
        var html = variables.ctx.html(autop(arguments.raw));
        var title = "";
        var m = reFindNoCase("<h[1-6][^>]*>([\s\S]*?)</h[1-6]>", html, 1, true);
        if (m.pos[1] > 0) {
            title = mid(html, m.pos[2], m.len[2]);
            html = trim(removeChars(html, m.pos[1], m.len[1]));
        }
        var showButton = (arguments.a.show_button ?: "yes") == "yes";
        var s = { title: title, text: trim(reReplace(variables.util().stripHtml(html), "\s+", " ", "all")), buttonText: showButton ? (arguments.a.button_text ?: "") : "",
                  url: variables.ctx.link(arguments.a.button_link ?: ""), layout: (arguments.a.type ?: "") == "boxed" ? "stacked" : "row",
                  newTab: (arguments.a.button_target ?: "") == "_blank" };
        // "Together, centred": the title and the button side by side in the middle.
        if ((arguments.a.tb_position ?: "") == "together" && (arguments.a.together_align ?: "center") == "center") s.class = "dpb-cta-centered";
        var bg = arguments.a.background_color ?: "";
        if (isColor(bg) && !reFind("^rgba\([^)]*,\s*0(\.0[0-9]*)?\)$", bg)) s.background = bg;
        else s.background = "transparent";
        if (isColor(arguments.a.button_background_color ?: "")) s.buttonColor = arguments.a.button_background_color;
        return newElement("cta", s);
    }

    private struct function portfolioElement(required struct a, required boolean carousel) {
        var number = num(arguments.a.number ?: "", 12);
        var more = (arguments.a.show_load_more ?: "") == "yes";
        var type = carousel ? "carousel" : (listFind("standard,gallery,masonry,pinterest", arguments.a.type ?: "standard") ? (arguments.a.type ?: "standard") : "standard");
        var cats = [];
        for (var c in listToArray(arguments.a.category ?: "")) { var slug = variables.ctx.term("portfolio-category", trim(c)); if (len(slug)) arrayAppend(cats, slug); }
        var order = lCase(arguments.a.order_by ?: "date");
        return newElement("portfolio", {
            type: type, columns: min(6, max(1, num(reReplace(arguments.a.columns ?: "3", "[^0-9]", "", "all"), 3))), category: arrayToList(cats),
            filter: (arguments.a.filter ?: "") == "yes", count: more ? 500 : number, show: number, more: more,
            ratio: listFind("square,landscape,portrait", arguments.a.image_size ?: "") ? arguments.a.image_size : (arguments.a.image_size ?: "") == "full" ? "original" : "square",
            gap: "normal", hover: "zoom", details: "none", order: order == "menu_order" ? "menu" : (order == "title" ? "title" : (order == "rand" ? "random" : "date"))
        });
    }

    private struct function blogElement(required struct a) {
        var cols = num(arguments.a.number_of_columns ?: "", 3);
        var cats = [];
        for (var c in listToArray(arguments.a.category ?: "")) { var slug = variables.ctx.term("category", trim(c)); if (len(slug)) arrayAppend(cats, slug); }
        return newElement("posts", { layout: cols == 1 ? "boxes" : ((arguments.a.type ?: "") == "masonry" ? "masonry" : "boxes"), columns: min(4, cols), count: num(arguments.a.number_of_posts ?: (arguments.a.number ?: ""), 40),
            category: arrayToList(cats), excerpt: val(arguments.a.text_length ?: 1) > 0, image: true });
    }

    /** Anchors and classes WPBakery elements may carry. */
    private array function withExtras(required array els, required struct a) {
        if (!arrayLen(arguments.els)) return arguments.els;
        if (len(arguments.a.el_id ?: "")) arguments.els[1].settings.anchor = arguments.a.el_id;
        if (len(arguments.a.el_class ?: "")) arguments.els[1].settings.class = arguments.a.el_class;
        var css = cssOf(arguments.a.css ?: "");
        if (!structIsEmpty(css.image)) arguments.els[1]._bg = css.image;
        return arguments.els;
    }

    private string function iconLabel(required struct a) {
        var name = lCase((a.ico_moon ?: "") & (a.fa_icon ?: "") & (a.fe_icon ?: ""));
        for (var n in ["facebook", "twitter", "instagram", "linkedin", "youtube", "pinterest", "houzz", "vimeo", "tumblr"]) if (find(n, name)) return uCase(left(n, 1)) & mid(n, 2, 20);
        return reReplace(arguments.a.link, "^https?://(www\.)?([^/]+).*$", "\2");
    }

    /** WPBakery keeps raw HTML base64- and URL-encoded. */
    private string function rawHtml(required string raw) {
        var r = trim(arguments.raw);
        if (reFind("^[A-Za-z0-9+/=\s]+$", r) && len(r) > 8) {
            try { return urlDecode(charsetEncode(binaryDecode(reReplace(r, "\s", "", "all"), "base64"), "utf-8"), "utf-8"); } catch (any e) {}
        }
        return r;
    }

    /** WordPress's automatic paragraphs (wpautop), enough for text written in its classic editor. */
    public string function autop(required string text) {
        var t = replace(arguments.text, chr(13), "", "all");
        if (!len(trim(t))) return "";
        if (!find(chr(10) & chr(10), trim(t)) && reFindNoCase("^\s*<(p|h[1-6]|ul|ol|div|table|blockquote|figure)\b", t)) return trim(t);
        var blocks = "table|thead|tfoot|caption|col|colgroup|tbody|tr|td|th|div|dl|dd|dt|ul|ol|li|pre|form|map|area|blockquote|address|math|style|p|h[1-6]|hr|fieldset|legend|section|article|aside|hgroup|header|footer|nav|figure|figcaption|details|menu|summary";
        t = reReplaceNoCase(t, "(<(" & blocks & ")[\s/>])", chr(10) & chr(10) & "\1", "all");
        t = reReplaceNoCase(t, "(</(" & blocks & ")>)", "\1" & chr(10) & chr(10), "all");
        var out = "";
        for (var chunk in listToArray(reReplace(t, "\n\s*\n", chr(1), "all"), chr(1))) {
            var c = trim(chunk);
            if (!len(c)) continue;
            if (reFindNoCase("^</?(" & blocks & ")[\s/>]", c)) out &= c & chr(10);
            else out &= "<p>" & replace(c, chr(10), "<br>" & chr(10), "all") & "</p>" & chr(10);
        }
        return trim(out);
    }

    // ---------------------------------------------------------------- building blocks

    private struct function newSection(required struct settings, required array columns) {
        return { id: newId(), settings: finishSettings(duplicate(arguments.settings), arguments.columns), columns: arguments.columns };
    }

    private numeric function num(any value, required numeric fallback) {
        var n = val(arguments.value ?: "");
        return n > 0 ? n : arguments.fallback;
    }

    private struct function newColumn(required numeric span, required array elements, required struct settings) {
        var s = duplicate(arguments.settings);
        s.span = arguments.span;
        return { id: newId(), settings: s, elements: arguments.elements };
    }

    private struct function newElement(required string type, required struct settings) {
        return { id: newId(), type: arguments.type, settings: arguments.settings };
    }

    private string function newId() { return lCase(left(replace(createUUID(), "-", "", "all"), 10)); }

    private void function warn(required string text) {
        if (!arrayFind(variables.notes, arguments.text)) arrayAppend(variables.notes, arguments.text);
    }

    private boolean function isColor(any value) {
        return isSimpleValue(arguments.value) && reFind("^(##[0-9a-fA-F]{3,8}|(rgb|hsl)a?\([0-9., %/]+\)|transparent)$", trim(arguments.value)) > 0;
    }

    private any function util() { return variables.ctx.util; }

}
