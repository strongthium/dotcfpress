/**
 * SVG uploads, kept as vectors (they scale sharply at any size) but made safe first. An SVG is XML and can carry
 * scripts, event handlers, links and references to other files, which run when someone opens the file directly. So an
 * upload is parsed and written again from an allowlist rather than stored as sent:
 *   - only drawing elements (shapes, text, gradients, patterns, masks, filters, <style>) are kept; <script>,
 *     <foreignObject>, animation, <iframe>, comments, processing instructions and editor data (Inkscape, Illustrator)
 *     are dropped, and <a> becomes a plain group;
 *   - event handlers (on…) and attributes in other namespaces go; href and url() may only point inside the file (#id)
 *     or at an embedded raster image (data:image/png|jpeg|gif|webp);
 *   - CSS loses @import and any url() that leaves the file;
 *   - a DOCTYPE with declarations (entities) is refused; the root's own <title>, <desc> and <metadata> are dropped
 *     (ImageMeta writes the library's in their place), and a viewBox is added when the file has only width and height,
 *     so it scales.
 *
 *   var svg = new core.Svg();
 *   var clean = svg.sanitize(text);          // throws DotCFPress.Invalid when it isn't a usable SVG
 *   var size = svg.dimensions(clean);       // { width, height } in CSS pixels (0 when unknown)
 */
component {

    variables.svgNs = "http://www.w3.org/2000/svg";
    variables.xlinkNs = "http://www.w3.org/1999/xlink";
    variables.elements = "svg,g,defs,symbol,use,switch,path,rect,circle,ellipse,line,polyline,polygon,text,tspan,textPath,title,desc,"
        & "linearGradient,radialGradient,stop,clipPath,mask,pattern,marker,image,style,filter,feBlend,feColorMatrix,feComponentTransfer,"
        & "feComposite,feConvolveMatrix,feDiffuseLighting,feDisplacementMap,feDistantLight,feDropShadow,feFlood,feFuncA,feFuncB,feFuncG,"
        & "feFuncR,feGaussianBlur,feImage,feMerge,feMergeNode,feMorphology,feOffset,fePointLight,feSpecularLighting,feSpotLight,feTile,feTurbulence";
    variables.maxNodes = 200000;

    /** The safe SVG text, or an error (type DotCFPress.Invalid) saying why it can't be used. */
    public string function sanitize(required string text) {
        var t = reReplace(arguments.text, "^\xEF\xBB\xBF|^" & chr(65279), "");
        if (reFindNoCase("<!ENTITY|<!DOCTYPE[^>]*\[", t)) throw(type = "DotCFPress.Invalid", message = "This SVG declares entities, which aren't allowed");
        t = reReplaceNoCase(t, "<!DOCTYPE[^>]*>", "", "all");
        var doc = "";
        try { doc = xmlParse(t); }
        catch (any e) { throw(type = "DotCFPress.Invalid", message = "This SVG isn't valid XML: " & left(e.message, 160)); }
        var root = doc.xmlRoot;
        // Files some tools write without xmlns: their unprefixed elements are taken as SVG (and get the namespace back).
        var ns = root.xmlNsURI ?: "";
        if (localName(root.xmlName) != "svg" || (ns != variables.svgNs && ns != ""))
            throw(type = "DotCFPress.Invalid", message = "This file isn't an SVG image (its root must be <svg>)");
        var state = { nodes: 0, xlink: false, ns: ns };
        var inner = children(root, state, true);
        var attrs = attributes(root, "svg", state);
        // Scales with its box: a viewBox from width and height when it has none.
        if (!reFindNoCase('\sviewBox="', attrs)) {
            var w = length(root.xmlAttributes.width ?: "");
            var h = length(root.xmlAttributes.height ?: "");
            if (w > 0 && h > 0) attrs &= ' viewBox="0 0 #num(w)# #num(h)#"';
        }
        return '<svg xmlns="#variables.svgNs#"' & (state.xlink ? ' xmlns:xlink="#variables.xlinkNs#"' : '') & attrs & '>' & inner & '</svg>' & chr(10);
    }

    /** Width and height in CSS pixels: from width/height when absolute, else from the viewBox; 0 when unknown. */
    public struct function dimensions(required string text) {
        var tag = reMatchNoCase("<svg\b[^>]*>", arguments.text);
        if (!arrayLen(tag)) return { width: 0, height: 0 };
        var a = function(n) { var m = reMatchNoCase('\s#n#="[^"]*"', tag[1]); return arrayLen(m) ? reReplace(m[1], '^[^"]*"|"$', "", "all") : ""; };
        var w = length(a("width"));
        var h = length(a("height"));
        var vb = listToArray(reReplace(trim(a("viewBox")), "[\s,]+", " ", "all"), " ");
        if (arrayLen(vb) == 4 && isNumeric(vb[3]) && isNumeric(vb[4]) && vb[3] > 0 && vb[4] > 0) {
            if (w <= 0 && h <= 0) { w = vb[3]; h = vb[4]; }
            else if (w <= 0) w = h * vb[3] / vb[4];
            else if (h <= 0) h = w * vb[4] / vb[3];
        }
        return { width: max(0, round(w)), height: max(0, round(h)) };
    }

    // ---------------------------------------------------------------- writing it again

    private string function children(required any node, required struct state, boolean isRoot = false) {
        var out = "";
        for (var c in arguments.node.xmlNodes) {
            if (++arguments.state.nodes > variables.maxNodes) throw(type = "DotCFPress.Invalid", message = "This SVG is too complex");
            if (c.xmlType == "TEXT" || c.xmlType == "CDATA") { out &= x(c.xmlValue ?: c.xmlText ?: ""); continue; }
            if (c.xmlType != "ELEMENT") continue;
            out &= element(c, arguments.state, arguments.isRoot);
        }
        return out;
    }

    private string function element(required any node, required struct state, boolean underRoot = false) {
        var n = arguments.node;
        if ((n.xmlNsURI ?: "") != arguments.state.ns) return "";
        var name = localName(n.xmlName);
        if (name == "a") name = "g"; // links do nothing in an <img>; keep what they wrap
        if (!listFind(variables.elements, name)) return "";
        if (arguments.underRoot && listFind("title,desc", name)) return ""; // the library's go in their place
        if (name == "style") return "<style>" & x(css(textOf(n))) & "</style>";
        return "<#name##attributes(n, name, arguments.state)#>" & children(n, arguments.state) & "</#name#>";
    }

    private string function attributes(required any node, required string element, required struct state) {
        var out = "";
        for (var k in arguments.node.xmlAttributes) {
            var v = arguments.node.xmlAttributes[k];
            var key = k;
            var lk = lCase(k);
            if (left(lk, 5) == "xmlns" || left(lk, 2) == "on") continue;
            if (find(":", k)) {
                if (lk == "xlink:href") { key = "xlink:href"; }
                else if (lk == "xml:space" || lk == "xml:lang") { key = lk; }
                else continue; // editor data and unknown namespaces
            }
            var compact = lCase(reReplace(v, "[\s\x00-\x1F]+", "", "all"));
            if (reFind("(javascript|vbscript|livescript):|data:text|expression\(|-moz-binding|behavior:", compact)) continue;
            if (listFindNoCase("href,xlink:href", key)) {
                if (!safeRef(v, listFind("image,feImage", arguments.element) > 0)) continue;
                if (key == "xlink:href") arguments.state.xlink = true;
            } else if (lk == "style") {
                v = css(v);
                if (!len(trim(v))) continue;
            } else if (findNoCase("url(", v) && !onlyLocalUrls(v)) {
                continue;
            }
            out &= ' #key#="#x(v)#"';
        }
        return out;
    }

    /** #id inside the file, or (for <image>) an embedded raster picture. */
    private boolean function safeRef(required string value, boolean image = false) {
        var v = trim(arguments.value);
        if (left(v, 1) == "##") return reFind("^##[\w.:-]+$", v) > 0;
        return arguments.image && reFindNoCase("^data:image/(png|jpe?g|gif|webp);base64,[A-Za-z0-9+/=\s]+$", v) > 0;
    }

    private boolean function onlyLocalUrls(required string value) {
        for (var u in reMatchNoCase("url\(\s*['""]?([^'"")]*)", arguments.value)) {
            if (!reFind("^url\(\s*['""]?##[\w.:-]+$", u)) return false;
        }
        return true;
    }

    /** CSS without @import, url() leaving the file, or script hooks. */
    private string function css(required string text) {
        var t = reReplaceNoCase(arguments.text, "@import[^;]*;?", "", "all");
        t = reReplaceNoCase(t, "(expression|-moz-binding|behavior)\s*[:(]", "x-blocked:", "all");
        t = reReplaceNoCase(t, "(javascript|vbscript)\s*:", "", "all");
        var out = t;
        for (var u in reMatchNoCase("url\([^)]*\)", t)) {
            var inner = trim(reReplace(mid(u, 5, len(u) - 5), "^['""]|['""]$", "", "all"));
            if (!(reFind("^##[\w.:-]+$", inner) || reFindNoCase("^data:image/(png|jpe?g|gif|webp);base64,[A-Za-z0-9+/=\s]+$", inner))) out = replace(out, u, "none", "all");
        }
        return out;
    }

    private string function textOf(required any node) {
        var t = "";
        for (var c in arguments.node.xmlNodes) if (c.xmlType == "TEXT" || c.xmlType == "CDATA") t &= (c.xmlValue ?: c.xmlText ?: "");
        return t;
    }

    private string function localName(required string name) { return listLast(arguments.name, ":"); }

    /** A length in CSS pixels (px, pt, pc, mm, cm, in, or none); 0 for %, em and anything else. */
    private numeric function length(required string value) {
        var v = lCase(trim(arguments.value));
        var m = reMatch("^([0-9]*\.?[0-9]+)(px|pt|pc|mm|cm|in)?$", v);
        if (!arrayLen(m)) return 0;
        var n = val(reReplace(v, "[a-z]+$", ""));
        var unit = reReplace(v, "^[0-9.]+", "");
        var factor = { "": 1, px: 1, pt: 4 / 3, pc: 16, mm: 96 / 25.4, cm: 96 / 2.54, in: 96 };
        return n * factor[unit];
    }

    private string function num(required numeric n) {
        return arguments.n == int(arguments.n) ? int(arguments.n) : reReplace(numberFormat(arguments.n, "0.####"), "0+$", "");
    }

    private string function x(required string s) {
        return replaceList(arguments.s, "&,<,>,""", "&amp;,&lt;,&gt;,&quot;");
    }

}
