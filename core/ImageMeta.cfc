/**
 * Writes an image's title, description, alt text, caption and keywords into the file itself as XMP (the metadata
 * Lightroom, Photoshop, Windows, macOS, Google Images and DAM tools read): in JPEG an APP1 segment, in WebP an "XMP "
 * chunk (the file becomes extended WebP when it wasn't), in PNG an iTXt chunk, in SVG a <title>, <desc> and <metadata>
 * (with the same XMP) at the top of the drawing. An earlier block is replaced, and the picture is left exactly as it
 * was. GIF and PDF are left alone.
 *
 *   new core.ImageMeta().embed(path, { title, description, alt, caption, keywords: [], creator, rights });
 */
component {

    variables.xmpNs = "http://ns.adobe.com/xap/1.0/";

    /** True when the file was written; false for a format it doesn't handle or a file it doesn't recognise. */
    public boolean function embed(required string path, required struct meta) {
        if (!fileExists(arguments.path)) return false;
        if (lCase(listLast(arguments.path, ".")) == "svg") return svg(arguments.path, arguments.meta);
        var hex = uCase(binaryEncode(fileReadBinary(arguments.path), "hex"));
        var xmp = hexOf(packet(arguments.meta));
        var out = "";
        if (left(hex, 4) == "FFD8") out = jpeg(hex, xmp);
        else if (left(hex, 8) == "52494646" && mid(hex, 17, 8) == "57454250") out = webp(hex, xmp);
        else if (left(hex, 16) == "89504E470D0A1A0A") out = png(hex, xmp);
        if (!len(out)) return false;
        // Written beside it and then moved over it, so a reader never sees half a file.
        var tmp = arguments.path & ".xmp-tmp";
        fileWrite(tmp, binaryDecode(out, "hex"));
        fileMove(tmp, arguments.path);
        return true;
    }

    /** The XMP packet (UTF-8 text). */
    public string function packet(required struct meta) {
        var m = arguments.meta;
        var alt = function(tag, value) {
            return len(trim(value)) ? "<#tag#><rdf:Alt><rdf:li xml:lang=""x-default"">#x(value)#</rdf:li></rdf:Alt></#tag#>" : "";
        };
        var subjects = "";
        for (var k in m.keywords ?: []) if (len(trim(k))) subjects &= "<rdf:li>#x(k)#</rdf:li>";
        return "<?xpacket begin=""" & chr(65279) & """ id=""W5M0MpCehiHzreSzNTczkc9d""?>"
            & "<x:xmpmeta xmlns:x=""adobe:ns:meta/""><rdf:RDF xmlns:rdf=""http://www.w3.org/1999/02/22-rdf-syntax-ns##"">"
            & "<rdf:Description rdf:about="""" xmlns:dc=""http://purl.org/dc/elements/1.1/"" xmlns:photoshop=""http://ns.adobe.com/photoshop/1.0/"""
            & " xmlns:Iptc4xmpCore=""http://iptc.org/std/Iptc4xmpCore/1.0/xmlns/"">"
            & alt("dc:title", m.title ?: "")
            & alt("dc:description", m.description ?: "")
            & (len(subjects) ? "<dc:subject><rdf:Bag>#subjects#</rdf:Bag></dc:subject>" : "")
            & (len(trim(m.creator ?: "")) ? "<dc:creator><rdf:Seq><rdf:li>#x(m.creator)#</rdf:li></rdf:Seq></dc:creator>" : "")
            & alt("dc:rights", m.rights ?: "")
            & (len(trim(m.caption ?: "")) ? "<photoshop:Headline>#x(m.caption)#</photoshop:Headline>" : "")
            & alt("Iptc4xmpCore:AltTextAccessibility", m.alt ?: "")
            & alt("Iptc4xmpCore:ExtDescrAccessibility", m.description ?: "")
            & "</rdf:Description></rdf:RDF></x:xmpmeta><?xpacket end=""w""?>";
    }

    // ---------------------------------------------------------------- SVG: title, desc and XMP metadata first in the root

    /**
     * Between <!--dp-meta--> and <!--/dp-meta-->, right after the opening <svg> tag: <title> (the name screen readers
     * and browsers show when the file is opened), <desc> and <metadata> with the XMP packet (what Illustrator writes, and
     * what image search and DAM tools read). Works on the files core/Svg.cfc wrote (attribute values escaped).
     */
    private boolean function svg(required string path, required struct meta) {
        var text = fileRead(arguments.path, "utf-8");
        text = reReplace(text, "<!--dp-meta-->[\s\S]*?<!--/dp-meta-->", "", "all");
        var open = reFindNoCase("<svg\b[^>]*>", text, 1, true);
        if (!open.pos[1]) return false;
        var m = arguments.meta;
        var xmp = reReplace(reReplace(packet(m), "<\?xpacket[^?]*\?>", "", "all"), chr(65279), "", "all");
        var block = "<!--dp-meta-->"
            & (len(trim(m.title ?: "")) ? "<title>#x(m.title)#</title>" : (len(trim(m.alt ?: "")) ? "<title>#x(m.alt)#</title>" : ""))
            & (len(trim(m.description ?: "")) ? "<desc>#x(m.description)#</desc>" : "")
            & "<metadata>" & xmp & "</metadata><!--/dp-meta-->";
        var at = open.pos[1] + open.len[1];
        var out = left(text, at - 1) & block & mid(text, at, len(text) - at + 1);
        var tmp = arguments.path & ".xmp-tmp";
        fileWrite(tmp, out, "utf-8");
        fileMove(tmp, arguments.path);
        return true;
    }

    // ---------------------------------------------------------------- JPEG: an APP1 segment after SOI (and APP0)

    private string function jpeg(required string hex, required string xmp) {
        var body = hexOf(variables.xmpNs) & "00" & arguments.xmp;
        var segLen = len(body) / 2 + 2;
        if (segLen > 65535) return "";
        var out = "FFD8";
        var pos = 5; // after SOI, in hex characters (1-based)
        var inserted = false;
        var n = len(arguments.hex);
        // The header segments up to the image data (SOS): keep them, drop an old XMP APP1, put ours after APP0.
        while (pos + 3 <= n && mid(arguments.hex, pos, 2) == "FF") {
            var marker = mid(arguments.hex, pos + 2, 2);
            if (marker == "DA" || marker == "D9") break;
            var size = inputBaseN(mid(arguments.hex, pos + 4, 4), 16);
            var seg = mid(arguments.hex, pos, 4 + size * 2);
            var isXmp = marker == "E1" && mid(seg, 9, len(hexOf(variables.xmpNs))) == hexOf(variables.xmpNs);
            if (!inserted && marker != "E0") { out &= "FFE1" & u16be(segLen) & body; inserted = true; }
            if (!isXmp) out &= seg;
            pos += 4 + size * 2;
        }
        if (!inserted) out &= "FFE1" & u16be(segLen) & body;
        return out & mid(arguments.hex, pos, n - pos + 1);
    }

    // ---------------------------------------------------------------- WebP: an "XMP " chunk, in the extended format

    private string function webp(required string hex, required string xmp) {
        var n = len(arguments.hex);
        var chunks = [];
        var pos = 25; // after "RIFF" size "WEBP"
        while (pos + 15 <= n) {
            var fourcc = mid(arguments.hex, pos, 8);
            var size = le32(mid(arguments.hex, pos + 8, 8));
            var padded = size + (size mod 2);
            arrayAppend(chunks, { id: fourcc, data: mid(arguments.hex, pos + 16, size * 2), all: mid(arguments.hex, pos, 16 + padded * 2) });
            pos += 16 + padded * 2;
        }
        if (!arrayLen(chunks)) return "";
        var vp8x = hexOf("VP8X");
        var xmpId = hexOf("XMP ");
        var out = "";
        if (chunks[1].id == vp8x) {
            // Already extended: set the XMP flag, keep every chunk but an old XMP one.
            var flags = bitOr(inputBaseN(left(chunks[1].data, 2), 16), 4);
            out = vp8x & le32h(10) & right("0" & formatBaseN(flags, 16), 2) & mid(chunks[1].data, 3, 18);
            for (var i = 2; i <= arrayLen(chunks); i++) if (chunks[i].id != xmpId) out &= chunks[i].all;
        } else {
            // Simple (one VP8 or VP8L chunk): an extended header with the canvas size and alpha first.
            var dims = webpSize(chunks[1]);
            if (!dims.w) return "";
            var flags2 = 4 + (dims.alpha ? 16 : 0);
            out = vp8x & le32h(10) & right("0" & formatBaseN(flags2, 16), 2) & "000000" & le24h(dims.w - 1) & le24h(dims.h - 1);
            for (var c in chunks) if (c.id != xmpId) out &= c.all;
        }
        var xmpLen = len(arguments.xmp) / 2;
        out &= xmpId & le32h(xmpLen) & arguments.xmp & (xmpLen mod 2 ? "00" : "");
        var riff = "52494646" & le32h(len(out) / 2 + 4) & "57454250";
        return riff & out;
    }

    /** Width, height and alpha of a VP8 (lossy) or VP8L (lossless) chunk. */
    private struct function webpSize(required struct chunk) {
        var d = arguments.chunk.data;
        if (arguments.chunk.id == hexOf("VP8 ") && mid(d, 7, 6) == "9D012A") {
            return { w: bitAnd(le16(mid(d, 13, 4)), 16383), h: bitAnd(le16(mid(d, 17, 4)), 16383), alpha: false };
        }
        if (arguments.chunk.id == hexOf("VP8L") && left(d, 2) == "2F") {
            // 14 bits width-1, 14 bits height-1, 1 bit alpha, least significant bit first.
            var b = [];
            for (var i = 0; i < 4; i++) arrayAppend(b, inputBaseN(mid(d, 3 + i * 2, 2), 16));
            var w = b[1] + bitAnd(b[2], 63) * 256 + 1;
            var h = bitSHRN(b[2], 6) + b[3] * 4 + bitAnd(b[4], 15) * 1024 + 1;
            return { w: w, h: h, alpha: bitAnd(bitSHRN(b[4], 4), 1) == 1 };
        }
        return { w: 0, h: 0, alpha: false };
    }

    // ---------------------------------------------------------------- PNG: an iTXt chunk before IEND

    private string function png(required string hex, required string xmp) {
        var n = len(arguments.hex);
        var out = left(arguments.hex, 16);
        var pos = 17;
        var keyword = hexOf("XML:com.adobe.xmp");
        while (pos + 23 <= n) {
            var size = inputBaseN(mid(arguments.hex, pos, 8), 16);
            var type = mid(arguments.hex, pos + 8, 8);
            var whole = mid(arguments.hex, pos, 24 + size * 2);
            if (type == hexOf("IEND")) {
                var data = keyword & "00" & "00" & "00" & "00" & "00" & arguments.xmp;
                var typeHex = hexOf("iTXt");
                out &= right("0000000" & formatBaseN(len(data) / 2, 16), 8) & typeHex & data & right("0000000" & formatBaseN(crc32(typeHex & data), 16), 8);
                return uCase(out & mid(arguments.hex, pos, n - pos + 1));
            }
            var isOld = type == hexOf("iTXt") && left(mid(arguments.hex, pos + 16, len(keyword) + 2), len(keyword)) == keyword;
            if (!isOld) out &= whole;
            pos += 24 + size * 2;
        }
        return "";
    }

    /** CRC-32 (as PNG uses) of hex bytes. */
    private numeric function crc32(required string hex) {
        if (!structKeyExists(variables, "crcTable")) {
            variables.crcTable = [];
            for (var n = 0; n < 256; n++) {
                var c = n;
                for (var k = 0; k < 8; k++) c = bitAnd(c, 1) ? bitXor(-306674912, bitSHRN(c, 1)) : bitSHRN(c, 1);
                arrayAppend(variables.crcTable, c);
            }
        }
        var crc = -1;
        for (var i = 1; i < len(arguments.hex); i += 2) {
            var byte = inputBaseN(mid(arguments.hex, i, 2), 16);
            crc = bitXor(variables.crcTable[bitAnd(bitXor(crc, byte), 255) + 1], bitSHRN(crc, 8));
        }
        crc = bitXor(crc, -1);
        return crc < 0 ? crc + 4294967296 : crc;
    }

    // ---------------------------------------------------------------- bytes

    private string function hexOf(required string text) { return uCase(binaryEncode(charsetDecode(arguments.text, "utf-8"), "hex")); }

    private string function x(required string s) {
        return replaceList(trim(arguments.s), "&,<,>,""", "&amp;,&lt;,&gt;,&quot;");
    }

    private numeric function le16(required string h) { return inputBaseN(mid(arguments.h, 3, 2) & left(arguments.h, 2), 16); }

    private numeric function le32(required string h) {
        return inputBaseN(mid(arguments.h, 7, 2) & mid(arguments.h, 5, 2) & mid(arguments.h, 3, 2) & left(arguments.h, 2), 16);
    }

    private string function le32h(required numeric v) {
        var h = right("0000000" & uCase(formatBaseN(arguments.v, 16)), 8);
        return mid(h, 7, 2) & mid(h, 5, 2) & mid(h, 3, 2) & left(h, 2);
    }

    private string function le24h(required numeric v) {
        var h = right("00000" & uCase(formatBaseN(arguments.v, 16)), 6);
        return mid(h, 5, 2) & mid(h, 3, 2) & left(h, 2);
    }

    private string function u16be(required numeric v) { return right("000" & uCase(formatBaseN(arguments.v, 16)), 4); }

}
