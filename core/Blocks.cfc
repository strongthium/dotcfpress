/**
 * The page builder's layouts: sections of columns of elements, kept as JSON with the post (posts.blocks) and turned
 * into the post's HTML when it is saved. Images are written as <img data-media-id> and dynamic parts (latest posts,
 * forms, galleries, videos, the table of contents) as shortcodes, so they are current whenever the page is shown.
 *
 * {"version":1,"sections":[{"id":"…","settings":{…},"columns":[{"id":"…","settings":{"span":6},"elements":[
 *     {"id":"…","type":"heading","settings":{"text":"Hello","level":2}}]}]}]}
 *
 * Styles: core/assets/blocks.css, linked by dp.head() on pages that use the builder. Themes may restyle the dpb-
 * classes; they use the theme's --accent, --text, --muted, --line and --radius when it has them.
 */
component {

    variables.inlineTags = "strong,b,em,i,u,s,a,br,code,mark,sub,sup,small,span";
    variables.richTags = variables.inlineTags & ",p,ul,ol,li,h1,h2,h3,h4,h5,h6,blockquote";

    public any function init(required any app) {
        variables.app = arguments.app;
        variables.util = arguments.app.util;
        return this;
    }

    /** The layout from its JSON (or as given), with every part in place; null when it isn't a layout. */
    public any function parse(any value) {
        var doc = isStruct(arguments.value) ? arguments.value : variables.util.fromJson(arguments.value ?: "", {});
        if (!isStruct(doc) || !isArray(doc.sections ?: "")) return javacast("null", "");
        return doc;
    }

    /**
     * The layout's JSON for the page builder, with each image's current address beside its id (mediaIdSrc, bgImageSrc,
     * mediaIdsSrc): the builder draws its previews from those. A layout written by an import, a script or the AI has
     * none, and a renamed image leaves an old one behind, so they're filled in afresh each time the editor opens.
     */
    public string function forEditor(any value) {
        var doc = parse(arguments.value);
        if (isNull(local.doc)) return isSimpleValue(arguments.value) ? arguments.value : "";
        previewSources(doc, false);
        return serializeJSON(doc);
    }

    /** Fills in the *Src addresses through a layout: slide images (in items) and backgrounds at full size, others large enough to look sharp. */
    private void function previewSources(required any node, boolean inItems = false) {
        if (isArray(arguments.node)) {
            for (var x in arguments.node) previewSources(x, arguments.inItems);
            return;
        }
        if (!isStruct(arguments.node)) return;
        var media = variables.app.media;
        for (var k in ["mediaId", "bgImage"]) {
            if (!structKeyExists(arguments.node, k) || !isSimpleValue(arguments.node[k])) continue;
            var m = val(arguments.node[k]) > 0 ? media.get(val(arguments.node[k])) : javacast("null", "");
            arguments.node[k & "Src"] = isNull(local.m) ? "" : media.fileUrl(m, k == "bgImage" || arguments.inItems ? 0 : 800);
        }
        if (isArray(arguments.node.mediaIds ?: "")) {
            // One address for each id, in the same order (the builder removes both by position).
            arguments.node.mediaIdsSrc = arrayMap(arguments.node.mediaIds, function(id) {
                var g = val(id) > 0 ? variables.app.media.get(val(id)) : javacast("null", "");
                return isNull(local.g) ? "" : variables.app.media.fileUrl(g, 320);
            });
        }
        for (var key in arguments.node) {
            var v = arguments.node[key];
            if (isStruct(v) || isArray(v)) previewSources(v, arguments.inItems || key == "items");
        }
    }

    /** The HTML of a layout (its JSON or the parsed struct). */
    public string function toHtml(any value) {
        var doc = parse(arguments.value);
        if (isNull(local.doc)) return "";
        var html = "";
        for (var section in doc.sections) if (isStruct(section)) html &= sectionHtml(section);
        return variables.app.hooks.applyFilters("blocks_html", html, { doc: doc });
    }

    /** A layout holding what a classic post had: one section, one column, its HTML as a text element (raw HTML with shortcodes). */
    public struct function fromClassic(required string html) {
        var type = find("[", arguments.html) || reFindNoCase("<(table|iframe|script|div|figure|form)\b", arguments.html) ? "html" : "text";
        var settings = type == "html" ? { code: arguments.html } : { html: arguments.html };
        return { version: 1, sections: [{ id: newId(), settings: {}, columns: [{ id: newId(), settings: { span: 12 }, elements: [
            { id: newId(), type: type, settings: settings }
        ] }] }] };
    }

    // ---------------------------------------------------------------- sections and columns

    private string function sectionHtml(required struct section) {
        var s = settingsOf(arguments.section);
        var classes = ["dpb-section", "dpb-w-" & pick(s, "width", "normal,wide,full,edge", "normal"), "dpb-pad-" & pick(s, "padding", "none,s,m,l,xl", "m")];
        var style = [];
        if (isColor(s.background ?: "")) arrayAppend(style, "--dpb-bg:" & s.background);
        if (isColor(s.textColor ?: "")) arrayAppend(style, "--dpb-fg:" & s.textColor);
        var bg = mediaUrl(s.bgImage ?: 0);
        if (len(bg)) {
            arrayAppend(classes, "dpb-has-image");
            arrayAppend(style, "--dpb-image:url('" & bg & "')");
            arrayAppend(style, "--dpb-overlay:" & (min(90, max(0, val(s.overlay ?: 40))) / 100));
        }
        if (len(s.background ?: "") || len(bg)) arrayAppend(classes, "dpb-filled");
        var minHeight = pick(s, "minHeight", "none,s,m,l,screen", "none");
        if (minHeight != "none") arrayAppend(classes, "dpb-min-" & minHeight);
        arrayAppend(classes, "dpb-valign-" & pick(s, "valign", "top,center,bottom,stretch", "top"));
        arrayAppend(classes, "dpb-stack-" & pick(s, "stack", "mobile,tablet,never", "mobile"));
        if ((s.reverse ?: false) == true) arrayAppend(classes, "dpb-reverse");
        // A second colour: the background fades from one to the other.
        if (isColor(s.background ?: "") && isColor(s.background2 ?: "")) {
            arrayAppend(style, "--dpb-bg2:" & s.background2);
            arrayAppend(style, "--dpb-angle:" & (val(s.angle ?: 135) mod 360) & "deg");
            arrayAppend(classes, "dpb-gradient");
        }
        if ((s.parallax ?: false) == true && len(bg)) arrayAppend(classes, "dpb-parallax");
        // Pulled up over the section before it, as a raised box (a card over a hero image).
        var overlap = pick(s, "overlap", "none,s,m,l", "none");
        if (overlap != "none") arrayAppend(classes, "dpb-overlap-" & overlap);
        if ((s.box ?: false) == true) arrayAppend(classes, "dpb-boxed");
        // Everything in the section centred (or right-aligned), unless an element says otherwise.
        var align = pick(s, "align", "left,center,right", "");
        if (len(align)) arrayAppend(classes, "dpb-align-" & align);
        if ((s.hideMobile ?: false) == true) arrayAppend(classes, "dpb-hide-mobile-section");
        if ((s.hideDesktop ?: false) == true) arrayAppend(classes, "dpb-hide-desktop-section");
        var html = '<section class="#classList(classes, s)#"#idAttr(s)##styleAttr(style)#><div class="dpb-inner">'
            & '<div class="dpb-row dpb-gap-#pick(s, "gap", "none,s,m,l", "m")#">';
        for (var col in arguments.section.columns ?: []) if (isStruct(col)) html &= columnHtml(col);
        return html & '</div></div></section>' & chr(10);
    }

    private string function columnHtml(required struct column) {
        var s = settingsOf(arguments.column);
        var span = min(12, max(1, val(s.span ?: 12)));
        var style = ["--dpb-span:" & span];
        var classes = ["dpb-col"];
        if (isColor(s.background ?: "")) {
            arrayAppend(style, "--dpb-col-bg:" & s.background);
            arrayAppend(classes, "dpb-col-filled");
        }
        if (isColor(s.textColor ?: "")) arrayAppend(style, "--dpb-fg:" & s.textColor);
        arrayAppend(classes, "dpb-col-" & pick(s, "valign", "top,center,bottom", "top"));
        // A picture behind the column (a box of text over a photo), which may grow slowly while hovered.
        var bg = mediaUrl(s.bgImage ?: 0);
        if (len(bg)) {
            arrayAppend(classes, "dpb-col-image");
            arrayAppend(style, "--dpb-col-image:url('" & bg & "')");
            arrayAppend(style, "--dpb-overlay:" & (min(90, max(0, val(s.overlay ?: 0))) / 100));
            if ((s.zoom ?: false) == true) arrayAppend(classes, "dpb-col-zoom");
        }
        // A thin frame drawn inside the column's edge.
        if (isColor(s.frame ?: "")) {
            arrayAppend(classes, "dpb-col-framed");
            arrayAppend(style, "--dpb-frame:" & s.frame);
        }
        var pad = pick(s, "padding", "none,s,m,l,xl", "");
        if (len(pad)) arrayAppend(classes, "dpb-col-pad-" & pad);
        var align = pick(s, "align", "left,center,right", "");
        if (len(align)) arrayAppend(classes, "dpb-align-" & align);
        var html = '<div class="#classList(classes, s)#"#styleAttr(style)#>';
        for (var el in arguments.column.elements ?: []) if (isStruct(el)) html &= elementHtml(el);
        return html & '</div>';
    }

    // ---------------------------------------------------------------- elements

    public string function elementHtml(required struct element) {
        var type = lCase(reReplace(arguments.element.type ?: "", "[^a-zA-Z0-9-]", "", "all"));
        var s = settingsOf(arguments.element);
        var inner = "";
        switch (type) {
            case "heading": inner = heading(s); break;
            case "text": inner = text(s); break;
            case "image": inner = image(s); break;
            case "button": inner = buttons(s); break;
            case "spacer": inner = '<div class="dpb-spacer" style="height:#min(400, max(0, val(s.height ?: 40)))#px" aria-hidden="true"></div>'; break;
            case "divider": inner = divider(s); break;
            case "quote": inner = quote(s); break;
            case "list": inner = list(s); break;
            case "video": inner = video(s); break;
            case "gallery": inner = gallery(s); break;
            case "feature": inner = feature(s); break;
            case "card": inner = card(s); break;
            case "cta": inner = cta(s); break;
            case "testimonial": inner = testimonial(s); break;
            case "stat": inner = stat(s); break;
            case "accordion": inner = accordion(s); break;
            case "posts":
                var postsLayout = pick(s, "layout", "list,boxes,masonry,minimal", "list");
                inner = postsLayout == "list"
                    ? '[posts count="#min(20, max(1, val(s.count ?: 3)))#"#len(s.category ?: '') ? ' category="' & attr(s.category) & '"' : ''#]'
                    : shortcode("blog", { layout: postsLayout, columns: s.columns ?: 3, count: s.count ?: 3, category: s.category ?: "",
                        excerpt: (s.excerpt ?: true) == true ? "yes" : "no", image: (s.image ?: true) == true ? "yes" : "no" });
                break;
            case "portfolio":
                inner = shortcode("portfolio", { type: s.type ?: "standard", columns: s.columns ?: 3, category: s.category ?: "", filter: (s.filter ?: false) == true ? "yes" : "no",
                    count: s.count ?: 12, show: (s.more ?: false) == true ? (s.show ?: 8) : 0, more: (s.more ?: false) == true ? "yes" : "no", ratio: s.ratio ?: "square",
                    gap: s.gap ?: "normal", hover: s.hover ?: "zoom", details: s.details ?: "category", order: s.order ?: "menu" });
                break;
            case "testimonials":
                inner = shortcode("testimonials", { layout: s.layout ?: "slider", category: s.category ?: "", count: s.count ?: 10, columns: s.columns ?: 1, autoplay: s.autoplay ?: 7, service: s.service ?: "" });
                break;
            case "slider": inner = slider(s); break;
            case "tabs": inner = tabs(s); break;
            case "progress": inner = progress(s); break;
            case "pricing": inner = pricing(s); break;
            case "team": inner = team(s); break;
            case "logos": inner = logos(s); break;
            case "videobutton": inner = videoButton(s); break;
            case "process": inner = process(s); break;
            case "map": inner = mapEmbed(s); break;
            case "message": inner = message(s); break;
            case "countdown": inner = countdown(s); break;
            case "pie": inner = pie(s); break;
            case "banner": inner = banner(s); break;
            case "form": inner = len(s.slug ?: "") ? '[form slug="#attr(s.slug)#"]' : ""; break;
            case "toc": inner = '[toc title="#attr(len(s.title ?: '') ? s.title : 'Contents')#"]'; break;
            case "html": inner = s.code ?: ""; break;
            case "code": inner = '<pre class="dpb-code"><code>#e(s.code ?: "")#</code></pre>'; break;
            default:
                // A plugin's element: its "block_<type>" filter makes the HTML.
                inner = variables.app.hooks.applyFilters("block_" & type, "", { settings: s, element: arguments.element });
        }
        if (!len(trim(inner))) return "";
        var classes = ["dpb-el", "dpb-el-" & type];
        if ((s.hideMobile ?: false) == true) arrayAppend(classes, "dpb-hide-mobile");
        if ((s.hideDesktop ?: false) == true) arrayAppend(classes, "dpb-hide-desktop");
        var space = pick(s, "space", "none,s,m,l", "m");
        if (space != "m") arrayAppend(classes, "dpb-space-" & space);
        return '<div class="#classList(classes, s)#"#idAttr(s)#>' & inner & '</div>';
    }

    private string function heading(required struct s) {
        var level = min(6, max(1, val(arguments.s.level ?: 2)));
        return '<h#level# class="dpb-heading"#textStyle(arguments.s)#>#inline(arguments.s.text ?: "")#</h#level#>';
    }

    private string function text(required struct s) {
        var html = rich(arguments.s.html ?: "");
        if (!reFindNoCase("^\s*<(p|ul|ol|h[1-6]|blockquote)\b", html) && len(trim(html))) html = "<p>" & html & "</p>";
        var size = pick(arguments.s, "size", "s,m,l", "m");
        var drop = (arguments.s.dropcap ?: false) == true ? " dpb-dropcap" : "";
        return '<div class="dpb-text dpb-size-#size##drop#"#textStyle(arguments.s)#>#html#</div>';
    }

    private string function image(required struct s) {
        var img = imgTag(arguments.s.mediaId ?: 0, arguments.s.alt ?: "", sizesFor(pick(arguments.s, "size", "full,l,m,s", "full")),
            trim(((arguments.s.rounded ?: false) == true ? "dpb-rounded" : "") & ((arguments.s.shadow ?: false) == true ? " dpb-shadow" : "")));
        if (!len(img)) return "";
        if (len(safeUrl(arguments.s.link ?: ""))) img = '<a href="#attr(safeUrl(arguments.s.link))#"#target(arguments.s)#>#img#</a>';
        var caption = len(trim(arguments.s.caption ?: "")) ? '<figcaption>#inline(arguments.s.caption)#</figcaption>' : "";
        return '<figure class="dpb-figure dpb-size-#pick(arguments.s, "size", "full,l,m,s", "full")# dpb-align-#pick(arguments.s, "align", "left,center,right", "center")#">#img##caption#</figure>';
    }

    private string function buttons(required struct s) {
        var html = button(arguments.s.text ?: "", arguments.s.url ?: "", pick(arguments.s, "style", "primary,outline,link", "primary"), arguments.s);
        if (len(trim(arguments.s.text2 ?: ""))) html &= button(arguments.s.text2, arguments.s.url2 ?: "", pick(arguments.s, "style2", "primary,outline,link", "outline"), arguments.s);
        if (!len(html)) return "";
        // Colours of its own instead of the theme's accent.
        var css = [];
        if (isColor(arguments.s.background ?: "")) arrayAppend(css, "--dpb-accent:" & arguments.s.background);
        if (isColor(arguments.s.textColor ?: "")) arrayAppend(css, "--dpb-btn-fg:" & arguments.s.textColor);
        var align = pick(arguments.s, "align", "left,center,right,stretch", "");
        return '<div class="dpb-buttons#len(align) ? ' dpb-justify-' & align : ''# dpb-btn-#pick(arguments.s, "size", "s,m,l", "m")#"#styleAttr(css)#>#html#</div>';
    }

    private string function button(required string label, required string href, required string style, required struct s) {
        if (!len(trim(arguments.label))) return "";
        var u = safeUrl(arguments.href);
        return '<a class="dpb-btn dpb-btn-#arguments.style#" href="#attr(len(u) ? u : '##')#"#target(arguments.s)#>#inline(arguments.label)#</a>';
    }

    private string function divider(required struct s) {
        // A length in pixels (a short accent line) or a width in percent.
        var length = min(1200, max(0, val(arguments.s.length ?: 0)));
        var style = [length > 0 ? "width:min(100%, " & length & "px)" : "width:" & min(100, max(5, val(arguments.s.width ?: 100))) & "%"];
        if (isColor(arguments.s.color ?: "")) arrayAppend(style, "border-color:" & arguments.s.color);
        var thick = min(12, max(0, val(arguments.s.thickness ?: 0)));
        if (thick > 0) arrayAppend(style, "border-top-width:" & thick & "px");
        return '<hr class="dpb-divider dpb-divider-#pick(arguments.s, "style", "solid,dashed,dotted", "solid")# dpb-align-#pick(arguments.s, "align", "left,center,right", "center")#"#styleAttr(style)#>';
    }

    private string function quote(required struct s) {
        if (!len(trim(arguments.s.text ?: ""))) return "";
        var cite = len(trim(arguments.s.cite ?: "")) ? '<cite>#inline(arguments.s.cite)#</cite>' : "";
        return '<blockquote class="dpb-quote dpb-quote-#pick(arguments.s, "style", "default,large,plain", "default")#"><p>#inline(arguments.s.text)#</p>#cite#</blockquote>';
    }

    private string function list(required struct s) {
        var items = itemsOf(arguments.s.items ?: "");
        if (!arrayLen(items)) return "";
        var style = pick(arguments.s, "style", "bullets,numbers,checks,icon,none", "bullets");
        var tag = style == "numbers" ? "ol" : "ul";
        var icon = left(reReplace(arguments.s.icon ?: "", "[""'\\<>;]", "", "all"), 4);
        var css = [];
        if (style == "icon" && len(icon)) arrayAppend(css, "--dpb-list-icon:" & chr(39) & icon & chr(39));
        if (isColor(arguments.s.color ?: "")) arrayAppend(css, "color:" & arguments.s.color);
        if (isColor(arguments.s.iconColor ?: "")) arrayAppend(css, "--dpb-list-mark:" & arguments.s.iconColor);
        var html = '<#tag# class="dpb-list dpb-list-#style# dpb-size-#pick(arguments.s, "size", "s,m,l", "m")#"#styleAttr(css)#>';
        for (var i in items) html &= '<li>#inline(isStruct(i) ? (i.text ?: "") : i)#</li>';
        return html & '</#tag#>';
    }

    private string function video(required struct s) {
        var u = trim(arguments.s.url ?: "");
        var title = len(trim(arguments.s.title ?: "")) ? arguments.s.title : "Video";
        var yt = reFindNoCase("(?:youtube(?:-nocookie)?\.com/(?:watch\?(?:.*&)?v=|embed/|shorts/|live/)|youtu\.be/)([A-Za-z0-9_-]{6,})", u, 1, true);
        if (yt.pos[1] > 0) return '[youtube id="#mid(u, yt.pos[2], yt.len[2])#" title="#attr(title)#"]';
        var vm = reFindNoCase("vimeo\.com/(?:video/)?(\d+)", u, 1, true);
        if (vm.pos[1] > 0)
            return '<div class="dp-embed"><iframe src="https://player.vimeo.com/video/#mid(u, vm.pos[2], vm.len[2])#?dnt=1" title="#attr(title)#" loading="lazy" allow="fullscreen; picture-in-picture" allowfullscreen></iframe></div>';
        if (reFindNoCase("^(https?://|/)[^""'<>\s]+\.(mp4|webm)(\?.*)?$", u))
            return '<video class="dpb-video" src="#attr(u)#" controls preload="metadata" playsinline></video>';
        return "";
    }

    private string function gallery(required struct s) {
        var ids = [];
        for (var i in (isArray(arguments.s.mediaIds ?: "") ? arguments.s.mediaIds : variables.util.splitList(arguments.s.mediaIds ?: ""))) {
            if (val(i) > 0) arrayAppend(ids, val(i));
        }
        return arrayLen(ids) ? '[gallery ids="#arrayToList(ids)#" columns="#min(6, max(1, val(arguments.s.columns ?: 3)))#"]' : "";
    }

    private string function feature(required struct s) {
        var icon = "";
        if (val(arguments.s.mediaId ?: 0)) icon = imgTag(arguments.s.mediaId, "", "4rem", "dpb-feature-img");
        else if (len(trim(arguments.s.icon ?: ""))) icon = '<span class="dpb-icon" aria-hidden="true">#e(left(arguments.s.icon, 8))#</span>';
        var title = len(trim(arguments.s.title ?: "")) ? '<h3>#inline(arguments.s.title)#</h3>' : "";
        var body = len(trim(arguments.s.text ?: "")) ? '<p>#inline(arguments.s.text)#</p>' : "";
        var more = len(trim(arguments.s.linkText ?: "")) && len(safeUrl(arguments.s.url ?: "")) ? '<a class="dpb-more" href="#attr(safeUrl(arguments.s.url))#">#inline(arguments.s.linkText)#</a>' : "";
        return '<div class="dpb-feature-box dpb-text-#pick(arguments.s, "align", "left,center,right", "left")#">#icon##title##body##more#</div>';
    }

    private string function card(required struct s) {
        var img = imgTag(arguments.s.mediaId ?: 0, arguments.s.alt ?: "", "(min-width: 60rem) 33vw, 100vw", "");
        var title = len(trim(arguments.s.title ?: "")) ? '<h3>#inline(arguments.s.title)#</h3>' : "";
        var body = len(trim(arguments.s.text ?: "")) ? '<p>#inline(arguments.s.text)#</p>' : "";
        var btn = button(arguments.s.buttonText ?: "", arguments.s.url ?: "", pick(arguments.s, "style", "primary,outline,link", "link"), arguments.s);
        if (!len(img & title & body & btn)) return "";
        return '<article class="dpb-card-box">#len(img) ? '<div class="dpb-card-media">' & img & '</div>' : ''#<div class="dpb-card-body">#title##body##btn#</div></article>';
    }

    private string function cta(required struct s) {
        var style = [];
        if (isColor(arguments.s.background ?: "")) arrayAppend(style, "--dpb-cta-bg:" & arguments.s.background);
        if (isColor(arguments.s.textColor ?: "")) arrayAppend(style, "--dpb-cta-fg:" & arguments.s.textColor);
        var title = len(trim(arguments.s.title ?: "")) ? '<h2>#inline(arguments.s.title)#</h2>' : "";
        var body = len(trim(arguments.s.text ?: "")) ? '<p>#inline(arguments.s.text)#</p>' : "";
        var btn = button(arguments.s.buttonText ?: "", arguments.s.url ?: "", "primary", arguments.s);
        if (isColor(arguments.s.buttonColor ?: "")) arrayAppend(style, "--dpb-accent:" & arguments.s.buttonColor);
        return '<div class="dpb-cta-box dpb-cta-#pick(arguments.s, "layout", "row,stacked", "row")#"#styleAttr(style)#><div class="dpb-cta-copy">#title##body#</div>#len(btn) ? '<div class="dpb-buttons">' & btn & '</div>' : ''#</div>';
    }

    private string function testimonial(required struct s) {
        if (!len(trim(arguments.s.quote ?: ""))) return "";
        var photo = imgTag(arguments.s.mediaId ?: 0, "", "4rem", "dpb-avatar");
        var who = len(trim(arguments.s.name ?: "")) ? '<strong>#inline(arguments.s.name)#</strong>' : "";
        if (len(trim(arguments.s.role ?: ""))) who &= '<span>#inline(arguments.s.role)#</span>';
        return '<figure class="dpb-testimonial-box"><blockquote><p>#inline(arguments.s.quote)#</p></blockquote>'
            & (len(photo & who) ? '<figcaption>#photo#<span class="dpb-who">#who#</span></figcaption>' : '') & '</figure>';
    }

    private string function stat(required struct s) {
        var n = e(arguments.s.prefix ?: "") & e(arguments.s.number ?: "") & e(arguments.s.suffix ?: "");
        if (!len(n)) return "";
        return '<div class="dpb-stat-box dpb-text-#pick(arguments.s, "align", "left,center,right", "center")#"><strong>#n#</strong>#len(trim(arguments.s.label ?: "")) ? '<span>' & inline(arguments.s.label) & '</span>' : ''#</div>';
    }

    private string function accordion(required struct s) {
        var items = itemsOf(arguments.s.items ?: "");
        if (!arrayLen(items)) return "";
        var html = '<div class="dpb-accordion-box"#(arguments.s.faq ?: false) == true ? ' data-dpb-faq' : ''#>';
        var first = true;
        for (var i in items) {
            if (!isStruct(i) || !len(trim(i.title ?: ""))) continue;
            html &= '<details#first && (arguments.s.openFirst ?: false) == true ? ' open' : ''#><summary>#inline(i.title)#</summary><div class="dpb-accordion-body">#rich(i.text ?: "")#</div></details>';
            first = false;
        }
        return html & '</div>';
    }

    // ---------------------------------------------------------------- more elements

    /** A slider of full-width slides: an image behind a title, text and a button each. */
    private string function slider(required struct s) {
        var slides = isArray(arguments.s.items ?: "") ? arguments.s.items : [];
        if (!arrayLen(slides)) return "";
        var height = pick(arguments.s, "height", "s,m,l,screen", "l");
        var align = pick(arguments.s, "align", "left,center,right", "center");
        var overlay = min(90, max(0, val(arguments.s.overlay ?: 35))) / 100;
        var auto = min(20, max(0, val(arguments.s.autoplay ?: 6)));
        var css = ["--dpb-overlay:" & overlay];
        if (isColor(arguments.s.titleColor ?: "")) arrayAppend(css, "--dpb-hero-title:" & arguments.s.titleColor);
        var html = '<div class="dpb-hero dpb-hero-#height# dpb-text-#align#"#styleAttr(css)#><div class="dp-slider" data-dp-slider data-per-view="1"#auto ? ' data-autoplay="' & auto * 1000 & '"' : ''#><div class="dp-slides">';
        var n = 0;
        for (var sl in slides) {
            if (!isStruct(sl)) continue;
            n++;
            var img = imgTag(sl.mediaId ?: 0, "", "100vw", "dpb-hero-bg");
            if (n == 1) img = replace(img, " data-media-id=", " data-eager data-media-id=");
            var btn = button(sl.buttonText ?: "", sl.url ?: "", "primary", { newTab: reFindNoCase("^https?://", sl.url ?: "") > 0 });
            if (len(trim(sl.buttonText2 ?: ""))) btn &= button(sl.buttonText2, sl.url2 ?: "", "outline", { newTab: reFindNoCase("^https?://", sl.url2 ?: "") > 0 });
            html &= '<div class="dpb-hero-slide dp-slide">' & img & '<div class="dpb-hero-copy">'
                & (len(trim(sl.eyebrow ?: "")) ? '<p class="dpb-hero-eyebrow">#inline(sl.eyebrow)#</p>' : '')
                & (len(trim(sl.title ?: "")) ? (n == 1 && (arguments.s.firstIsH1 ?: false) == true ? '<h1>#inline(sl.title)#</h1>' : '<h2>#inline(sl.title)#</h2>') : '')
                & (len(trim(sl.text ?: "")) ? '<p>#inline(sl.text)#</p>' : '')
                & (len(btn) ? '<div class="dpb-buttons">#btn#</div>' : '') & '</div></div>';
        }
        html &= '</div></div>';
        // A hint at the bottom that the page goes on.
        if (len(trim(arguments.s.scrollHint ?: ""))) html &= '<a class="dpb-hero-scroll" href="##after-hero">#inline(arguments.s.scrollHint)#</a>';
        return html & '</div>' & (len(trim(arguments.s.scrollHint ?: "")) ? '<span id="after-hero"></span>' : '');
    }

    private string function tabs(required struct s) {
        var items = isArray(arguments.s.items ?: "") ? arguments.s.items : [];
        if (!arrayLen(items)) return "";
        var uid = "t" & left(hash(serializeJSON(items)), 8);
        var head = '<div class="dpb-tablist" role="tablist">';
        var body = "";
        var i = 0;
        for (var it in items) {
            if (!isStruct(it)) continue;
            i++;
            head &= '<button type="button" role="tab" id="#uid#-t#i#" aria-controls="#uid#-p#i#" aria-selected="#i == 1 ? "true" : "false"#">#inline(it.title ?: "Tab " & i)#</button>';
            body &= '<div role="tabpanel" id="#uid#-p#i#" aria-labelledby="#uid#-t#i#" class="dpb-tabpanel"#i == 1 ? '' : ' hidden'#>#rich(it.text ?: "")#</div>';
        }
        return '<div class="dpb-tabs-box dpb-tabs-#pick(arguments.s, "style", "line,boxed", "line")#" data-dp-tabs>' & head & '</div>' & body & '</div>';
    }

    private string function progress(required struct s) {
        var items = isArray(arguments.s.items ?: "") ? arguments.s.items : [];
        if (!arrayLen(items)) return "";
        var html = '<div class="dpb-progress-box" data-dp-fill>';
        for (var it in items) {
            if (!isStruct(it)) continue;
            var pct = min(100, max(0, val(it.percent ?: 0)));
            html &= '<div class="dpb-bar"><div class="dpb-bar-label"><span>#inline(it.label ?: "")#</span><span>#pct#%</span></div>'
                & '<div class="dpb-bar-track" role="progressbar" aria-valuenow="#pct#" aria-valuemin="0" aria-valuemax="100" aria-label="#attr(variables.util.stripHtml(it.label ?: ""))#"><span style="width:#pct#%"></span></div></div>';
        }
        return html & '</div>';
    }

    private string function pricing(required struct s) {
        var features = itemsOf(arguments.s.features ?: "");
        var html = '<div class="dpb-pricing-box#(arguments.s.featured ?: false) == true ? ' is-featured' : ''#">'
            & (len(trim(arguments.s.badge ?: "")) ? '<p class="dpb-pricing-badge">#inline(arguments.s.badge)#</p>' : '')
            & '<h3>#inline(arguments.s.title ?: "")#</h3>'
            & '<p class="dpb-price"><strong>#e(arguments.s.price ?: "")#</strong>#len(trim(arguments.s.period ?: "")) ? '<span>' & e(arguments.s.period) & '</span>' : ''#</p>';
        if (arrayLen(features)) {
            html &= '<ul>';
            for (var f in features) html &= '<li>#inline(f)#</li>';
            html &= '</ul>';
        }
        var btn = button(arguments.s.buttonText ?: "", arguments.s.url ?: "", (arguments.s.featured ?: false) == true ? "primary" : "outline", arguments.s);
        return html & (len(btn) ? '<div class="dpb-buttons dpb-justify-stretch">#btn#</div>' : '') & '</div>';
    }

    private string function team(required struct s) {
        var img = imgTag(arguments.s.mediaId ?: 0, arguments.s.name ?: "", "(min-width: 60rem) 25vw, 100vw", "");
        var links = "";
        for (var line in itemsOf(arguments.s.links ?: "")) {
            var label = trim(listFirst(line, "|"));
            var href = safeUrl(listLen(line, "|") > 1 ? trim(listRest(line, "|")) : label);
            if (len(href)) links &= '<li><a href="#attr(href)#" rel="noopener" target="_blank">#e(label)#</a></li>';
        }
        return '<figure class="dpb-team-box">#len(img) ? '<div class="dpb-team-photo">' & img & '</div>' : ''#<figcaption><h3>#inline(arguments.s.name ?: "")#</h3>'
            & (len(trim(arguments.s.role ?: "")) ? '<p class="dpb-team-role">#inline(arguments.s.role)#</p>' : '')
            & (len(trim(arguments.s.text ?: "")) ? '<p>#inline(arguments.s.text)#</p>' : '')
            & (len(links) ? '<ul class="dpb-team-links">#links#</ul>' : '') & '</figcaption></figure>';
    }

    /** Logos of clients or partners: a row, or a slider; greyed until hovered when asked. */
    private string function logos(required struct s) {
        var ids = isArray(arguments.s.mediaIds ?: "") ? arguments.s.mediaIds : variables.util.splitList(arguments.s.mediaIds ?: "");
        if (!arrayLen(ids)) return "";
        var cols = min(8, max(2, val(arguments.s.columns ?: 5)));
        var slide = (arguments.s.carousel ?: false) == true;
        var html = '<div class="dpb-logos-box#(arguments.s.grey ?: true) == true ? ' is-grey' : ''#" style="--dp-cols:#cols#">'
            & (slide ? '<div class="dp-slider" data-dp-slider data-per-view="#cols#" data-autoplay="4000"><div class="dp-slides">' : '<div class="dpb-logos-row">');
        for (var id in ids) {
            var img = imgTag(id, "", "12rem", "");
            if (len(img)) html &= '<div class="dpb-logo' & (slide ? ' dp-slide' : '') & '">' & img & '</div>';
        }
        return html & (slide ? '</div></div>' : '</div>') & '</div>';
    }

    private string function videoButton(required struct s) {
        var u = trim(arguments.s.url ?: "");
        var embed = "";
        var yt = reFindNoCase("(?:youtube(?:-nocookie)?\.com/(?:watch\?(?:.*&)?v=|embed/|shorts/|live/)|youtu\.be/)([A-Za-z0-9_-]{6,})", u, 1, true);
        var vm = reFindNoCase("vimeo\.com/(?:video/)?(\d+)", u, 1, true);
        if (yt.pos[1] > 0) embed = "https://www.youtube-nocookie.com/embed/" & mid(u, yt.pos[2], yt.len[2]) & "?autoplay=1";
        else if (vm.pos[1] > 0) embed = "https://player.vimeo.com/video/" & mid(u, vm.pos[2], vm.len[2]) & "?autoplay=1&dnt=1";
        if (!len(embed)) return "";
        var label = len(trim(arguments.s.label ?: "")) ? arguments.s.label : "Play the video";
        var poster = imgTag(arguments.s.mediaId ?: 0, "", "(min-width: 60rem) 60vw, 100vw", "");
        return '<a class="dpb-video-button#len(poster) ? ' has-poster' : ''#" href="#attr(u)#" data-dp-video="#attr(embed)#" aria-label="#attr(label)#">#poster#'
            & '<span class="dpb-play" aria-hidden="true"></span>#len(poster) ? '' : '<span class="dpb-play-label">' & e(label) & '</span>'#</a>';
    }

    private string function process(required struct s) {
        var items = isArray(arguments.s.items ?: "") ? arguments.s.items : [];
        if (!arrayLen(items)) return "";
        var html = '<ol class="dpb-process-box" style="--dp-cols:#min(6, max(1, arrayLen(items)))#">';
        for (var it in items) {
            if (!isStruct(it)) continue;
            html &= '<li><h3>#inline(it.title ?: "")#</h3>#len(trim(it.text ?: "")) ? '<p>' & inline(it.text) & '</p>' : ''#</li>';
        }
        return html & '</ol>';
    }

    /** A map of an address (Google Maps, loaded lazily; the link works without it). */
    private string function mapEmbed(required struct s) {
        var address = trim(arguments.s.address ?: "");
        if (!len(address)) return "";
        var zoom = min(20, max(3, val(arguments.s.zoom ?: 14)));
        var q = encodeForURL(address);
        return '<div class="dpb-map-box" style="height:#min(800, max(200, val(arguments.s.height ?: 400)))#px">'
            & '<iframe src="https://maps.google.com/maps?q=#q#&z=#zoom#&output=embed" title="Map: #attr(address)#" loading="lazy" referrerpolicy="no-referrer-when-downgrade"></iframe></div>'
            & '<p class="dpb-map-link"><a href="https://www.google.com/maps/search/?api=1&query=#q#" rel="noopener" target="_blank">Directions to #e(address)#</a></p>';
    }

    private string function message(required struct s) {
        if (!len(trim((arguments.s.title ?: "") & (arguments.s.text ?: "")))) return "";
        var kind = pick(arguments.s, "style", "info,success,warning,error", "info");
        return '<div class="dpb-message dpb-message-#kind#" role="#kind == 'error' || kind == 'warning' ? 'alert' : 'note'#">'
            & (len(trim(arguments.s.title ?: "")) ? '<strong>#inline(arguments.s.title)#</strong>' : '')
            & (len(trim(arguments.s.text ?: "")) ? '<p>#inline(arguments.s.text)#</p>' : '') & '</div>';
    }

    private string function countdown(required struct s) {
        var d = arguments.s.date ?: "";
        if (!len(d) || !isDate(replace(d, "T", " "))) return "";
        var iso = dateTimeFormat(parseDateTime(replace(d, "T", " ")), "yyyy-mm-dd'T'HH:nn:ss");
        var html = '<div class="dpb-countdown-box" data-dp-countdown="#iso#" role="timer" aria-label="#attr(arguments.s.label ?: 'Time left')#">';
        for (var u in [["days", "Days"], ["hours", "Hours"], ["minutes", "Minutes"], ["seconds", "Seconds"]])
            html &= '<div><strong data-unit="#u[1]#">00</strong><span>#u[2]#</span></div>';
        return html & '</div>';
    }

    /** A number in a ring filled to its share (85% of a circle). */
    private string function pie(required struct s) {
        var pct = min(100, max(0, val(arguments.s.percent ?: 75)));
        return '<div class="dpb-pie-box" data-dp-fill><div class="dpb-pie" style="--dp-pct:#pct#" role="img" aria-label="#pct#%"><strong>#pct#%</strong></div>'
            & (len(trim(arguments.s.title ?: "")) ? '<h3>#inline(arguments.s.title)#</h3>' : '')
            & (len(trim(arguments.s.text ?: "")) ? '<p>#inline(arguments.s.text)#</p>' : '') & '</div>';
    }

    /** An image with its title over it, linked (an interactive banner). */
    private string function banner(required struct s) {
        var img = imgTag(arguments.s.mediaId ?: 0, arguments.s.alt ?: "", "(min-width: 60rem) 50vw, 100vw", "");
        if (!len(img)) return "";
        var inner = '#img#<span class="dpb-banner-copy">'
            & (len(trim(arguments.s.subtitle ?: "")) ? '<span class="dpb-banner-sub">#inline(arguments.s.subtitle)#</span>' : '')
            & (len(trim(arguments.s.title ?: "")) ? '<span class="dpb-banner-title">#inline(arguments.s.title)#</span>' : '') & '</span>';
        var href = safeUrl(arguments.s.url ?: "");
        return len(href) ? '<a class="dpb-banner-box" href="#attr(href)#"#target(arguments.s)#>#inner#</a>' : '<div class="dpb-banner-box">#inner#</div>';
    }

    /** A shortcode with its attributes (escaped), for listings that are built when the page is shown. */
    private string function shortcode(required string tag, required struct attrs) {
        var out = "[" & arguments.tag;
        for (var k in arguments.attrs) out &= " " & lCase(k) & '="' & reReplace(toString(arguments.attrs[k]), "[""\[\]]", "", "all") & '"';
        return out & "]";
    }

    // ---------------------------------------------------------------- the FAQ for search engines

    /** Questions and answers of the layout's accordions marked as FAQ: [{question, answer}] (for FAQPage data). */
    public array function faq(any value) {
        var doc = parse(arguments.value);
        var out = [];
        if (isNull(local.doc)) return out;
        for (var section in doc.sections) for (var col in section.columns ?: []) for (var el in col.elements ?: []) {
            if ((el.type ?: "") != "accordion" || (el.settings.faq ?: false) != true) continue;
            for (var i in itemsOf(el.settings.items ?: "")) {
                if (isStruct(i) && len(trim(i.title ?: "")) && len(trim(i.text ?: "")))
                    arrayAppend(out, { question: variables.util.stripHtml(i.title), answer: variables.util.stripHtml(i.text) });
            }
        }
        return out;
    }

    // ---------------------------------------------------------------- helpers

    private string function imgTag(any mediaId, string alt = "", string sizes = "", string cls = "") {
        var m = variables.app.media.get(val(arguments.mediaId));
        if (isNull(local.m)) return "";
        var altText = len(trim(arguments.alt)) ? arguments.alt : m.alt;
        var dims = val(m.width) ? ' width="#m.width#" height="#m.height#"' : "";
        return '<img src="#attr(variables.app.media.fileUrl(m))#" data-media-id="#m.id#" alt="#attr(altText)#"#dims#'
            & (len(arguments.sizes) ? ' data-sizes="#attr(arguments.sizes)#"' : '') & (len(arguments.cls) ? ' class="#attr(arguments.cls)#"' : '') & '>';
    }

    private string function mediaUrl(any id) {
        var m = variables.app.media.get(val(arguments.id));
        return isNull(local.m) ? "" : reReplace(variables.app.media.fileUrl(m), "['()\s]", "", "all");
    }

    private string function sizesFor(required string size) {
        switch (arguments.size) {
            case "s": return "20rem";
            case "m": return "(min-width: 40rem) 32rem, 100vw";
            case "l": return "(min-width: 60rem) 48rem, 100vw";
        }
        return "(min-width: 72rem) 72rem, 100vw";
    }

    private struct function settingsOf(required struct item) {
        return isStruct(arguments.item.settings ?: "") ? arguments.item.settings : {};
    }

    /** s[key] when it is one of the allowed values, else the fallback. */
    private string function pick(required struct s, required string key, required string allowed, required string fallback) {
        var v = lCase(trim(toString(arguments.s[arguments.key] ?: "")));
        return listFind(arguments.allowed, v) ? v : arguments.fallback;
    }

    private string function classList(required array classes, required struct s) {
        var extra = reReplace(trim(arguments.s["class"] ?: ""), "[^A-Za-z0-9_ -]", "", "all");
        return arrayToList(arguments.classes, " ") & (len(extra) ? " " & extra : "");
    }

    private string function idAttr(required struct s) {
        var a = reReplace(trim(arguments.s.anchor ?: ""), "[^A-Za-z0-9_-]", "", "all");
        return len(a) ? ' id="#a#"' : "";
    }

    private string function styleAttr(required array style) {
        return arrayLen(arguments.style) ? ' style="#attr(arrayToList(arguments.style, ';'))#"' : "";
    }

    private string function textStyle(required struct s) {
        var style = [];
        var align = pick(arguments.s, "align", "left,center,right,justify", "");
        if (len(align)) arrayAppend(style, "text-align:" & align);
        if (isColor(arguments.s.color ?: "")) arrayAppend(style, "color:" & arguments.s.color);
        return styleAttr(style);
    }

    private string function target(required struct s) {
        return (arguments.s.newTab ?: false) == true ? ' target="_blank" rel="noopener"' : "";
    }

    private boolean function isColor(any value) {
        return isSimpleValue(arguments.value) && reFind("^(##[0-9a-fA-F]{3,8}|(rgb|hsl)a?\([0-9., %/]+\)|var\(--[a-z0-9-]+\)|transparent)$", trim(arguments.value)) > 0;
    }

    private string function safeUrl(any value) {
        var u = trim(toString(arguments.value ?: ""));
        if (!len(u) || reFindNoCase("^\s*(javascript|data|vbscript):", u)) return "";
        return left(u, 1) == "/" && left(u, 2) != "//" ? variables.app.router.link(u) : u;
    }

    private array function itemsOf(any value) {
        if (isArray(arguments.value)) return arguments.value;
        var out = [];
        for (var line in listToArray(toString(arguments.value), chr(10))) if (len(trim(line))) arrayAppend(out, trim(line));
        return out;
    }

    private string function e(any text = "") { return variables.util.e(arguments.text); }
    private string function attr(any text = "") { return variables.util.attr(arguments.text); }

    private string function newId() { return lCase(left(replace(createUUID(), "-", "", "all"), 10)); }

    /** Inline HTML only (bold, italic, links…): what headings, buttons and captions may hold. */
    public string function inline(any html = "") { return clean(toString(arguments.html), variables.inlineTags); }

    /** Paragraphs, lists, subheadings and inline HTML: what a text element may hold. */
    public string function rich(any html = "") { return clean(toString(arguments.html), variables.richTags); }

    /**
     * Keeps the allowed tags without their attributes, except a link's href, target and rel, a block's text-align and a
     * colour; drops the rest but keeps their text. A span stays only when it carries a colour.
     */
    private string function clean(required string html, required string allowed) {
        var src = reReplaceNoCase(arguments.html, "<(script|style|iframe|object|embed|template|noscript)\b[\s\S]*?</\1\s*>", "", "all");
        src = reReplace(src, "<!--[\s\S]*?-->", "", "all");
        var out = "";
        var pos = 1;
        var spans = [];
        while (true) {
            var m = reFind("<(/?)([a-zA-Z][a-zA-Z0-9]*)([^>]*)>", src, pos, true);
            if (m.pos[1] == 0) break;
            out &= mid(src, pos, m.pos[1] - pos);
            var closing = m.len[2] > 0;
            var tag = lCase(mid(src, m.pos[3], m.len[3]));
            var attrs = m.len[4] > 0 ? mid(src, m.pos[4], m.len[4]) : "";
            if (tag == "b") tag = "strong";
            if (tag == "i") tag = "em";
            if (listFind(arguments.allowed, tag)) {
                if (tag == "span") {
                    // Only spans with a colour are kept; their closing tags follow the same choice.
                    if (closing) { if (arrayLen(spans)) { if (spans[arrayLen(spans)]) out &= "</span>"; arrayDeleteAt(spans, arrayLen(spans)); } }
                    else {
                        var spanStyle = safeStyle(tag, attrs);
                        arrayAppend(spans, len(spanStyle) > 0);
                        if (len(spanStyle)) out &= '<span style="#spanStyle#">';
                    }
                }
                else if (closing) out &= "</" & tag & ">";
                else if (tag == "br") out &= "<br>";
                else if (tag == "a") out &= linkTag(attrs);
                else {
                    var st = safeStyle(tag, attrs);
                    out &= "<" & tag & (len(st) ? ' style="#st#"' : "") & ">";
                }
            }
            pos = m.pos[1] + m.len[1];
        }
        if (pos <= len(src)) out &= mid(src, pos, len(src) - pos + 1);
        return reReplace(out, "<(span|p)( style=""[^""]*"")?></\1>", "", "all");
    }

    /** The part of a style attribute that may stay: text-align on blocks, a colour on anything. */
    private string function safeStyle(required string tag, required string attrs) {
        var m = reFindNoCase("\bstyle\s*=\s*(""([^""]*)""|'([^']*)')", arguments.attrs, 1, true);
        if (m.pos[1] == 0) return "";
        var css = m.pos[3] > 0 ? mid(arguments.attrs, m.pos[3], m.len[3]) : mid(arguments.attrs, m.pos[4], m.len[4]);
        css = replace(css, "&quot;", "", "all");
        var out = [];
        for (var decl in listToArray(css, ";")) {
            var prop = lCase(trim(listFirst(decl, ":")));
            var value = trim(listRest(decl, ":"));
            value = trim(reReplaceNoCase(value, "!important", ""));
            if (prop == "text-align" && listFind("p,h1,h2,h3,h4,h5,h6,li,ul,ol,blockquote", arguments.tag) && listFind("left,center,right,justify", lCase(value)))
                arrayAppend(out, "text-align:" & lCase(value));
            else if (prop == "color" && isColor(value)) arrayAppend(out, "color:" & value);
        }
        return arrayToList(out, ";");
    }

    private string function linkTag(required string attrs) {
        var href = "";
        var m = reFindNoCase("\bhref\s*=\s*(""([^""]*)""|'([^']*)'|([^\s>]+))", arguments.attrs, 1, true);
        if (m.pos[1] > 0) {
            for (var i = 3; i <= 5; i++) if (m.pos[i] > 0) { href = mid(arguments.attrs, m.pos[i], m.len[i]); break; }
        }
        href = replaceList(href, "&amp;,&quot;", "&,""");
        if (reFindNoCase("^\s*(javascript|data|vbscript):", href)) href = "";
        var out = '<a href="#attr(len(href) ? href : '##')#"';
        if (reFindNoCase("\btarget\s*=\s*[""']?_blank", arguments.attrs)) out &= ' target="_blank" rel="noopener"';
        var st = safeStyle("a", arguments.attrs);
        if (len(st)) out &= ' style="#st#"';
        return out & ">";
    }

}
