/**
 * Small helpers used everywhere: escaping, slugs, dates, tokens, passwords, text extraction.
 */
component {

    // ---------------------------------------------------------------- escaping

    /** Text for HTML: the five characters that matter, nothing else (the page stays small and readable). */
    public string function e(any text = "") {
        var s = toString(arguments.text);
        if (!reFind("[&<>""']", s)) return s;
        return replaceList(replace(s, "&", "&amp;", "all"), "<,>,"",'", "&lt;,&gt;,&quot;,&##39;");
    }

    /** A value for a quoted HTML attribute. */
    public string function attr(any text = "") {
        return e(arguments.text);
    }

    public string function js(any value) {
        // JSON is valid JavaScript; </script> can't end the block it is written in.
        return replace(serializeJSON(arguments.value), "</", "<\/", "all");
    }

    public string function xml(any text = "") {
        return xmlFormat(toString(arguments.text));
    }

    // ---------------------------------------------------------------- text

    public string function slugify(required string text, numeric maxLength = 80) {
        var s = lCase(trim(arguments.text));
        // Common accented letters to plain ones, then anything else that is not a letter or digit to a dash.
        var from = "à,á,â,ã,ä,å,æ,ç,è,é,ê,ë,ì,í,î,ï,ñ,ò,ó,ô,õ,ö,ø,ù,ú,û,ü,ý,ÿ,ß,œ";
        var to = "a,a,a,a,a,a,ae,c,e,e,e,e,i,i,i,i,n,o,o,o,o,o,o,u,u,u,u,y,y,ss,oe";
        s = replaceList(s, from, to);
        // Apostrophes join the word (that's: thats), as WordPress does.
        s = reReplace(s, "['’‘]|&##0?39;|&rsquo;|&lsquo;", "", "all");
        s = reReplace(s, "&[a-z0-9##]+;", "-", "all");
        s = reReplace(s, "[^a-z0-9]+", "-", "all");
        s = reReplace(s, "^-+|-+$", "", "all");
        if (len(s) > arguments.maxLength) s = reReplace(left(s, arguments.maxLength), "-+[^-]*$", "");
        return len(s) ? s : "item";
    }

    /** Plain text of some HTML: tags out, entities of the common kinds decoded, whitespace collapsed. */
    public string function stripHtml(any html = "") {
        var s = toString(arguments.html);
        s = reReplaceNoCase(s, "<(script|style|noscript|template)[^>]*>[\s\S]*?</\1>", " ", "all");
        s = reReplace(s, "<br\s*/?>|</(p|div|li|h[1-6]|tr|blockquote|section|article)>", chr(10), "all");
        s = reReplace(s, "<[^>]+>", " ", "all");
        s = replaceList(s, "&nbsp;,&amp;,&lt;,&gt;,&quot;,&##39;,&rsquo;,&lsquo;,&rdquo;,&ldquo;,&mdash;,&ndash;,&hellip;",
            " ,&,<,>,"",',',',"","",—,–,…");
        s = reReplace(s, "[ \t\r]+", " ", "all");
        s = reReplace(s, "\n\s*\n+", chr(10) & chr(10), "all");
        return trim(s);
    }

    public string function truncateWords(required string text, numeric words = 40, string more = "…") {
        var list = listToArray(reReplace(trim(arguments.text), "\s+", " ", "all"), " ");
        if (arrayLen(list) <= arguments.words) return arrayToList(list, " ");
        return arrayToList(arraySlice(list, 1, arguments.words), " ") & arguments.more;
    }

    public string function truncateChars(required string text, numeric chars = 160) {
        var t = trim(arguments.text);
        if (len(t) <= arguments.chars) return t;
        var cut = left(t, arguments.chars - 1);
        var space = len(cut) - find(" ", reverse(cut)) + 1;
        if (space > arguments.chars * 0.6) cut = left(cut, space - 1);
        return reReplace(cut, "[\s,;:.-]+$", "") & "…";
    }

    public numeric function wordCount(required string text) {
        var t = trim(reReplace(arguments.text, "\s+", " ", "all"));
        return len(t) ? listLen(t, " ") : 0;
    }

    /**
     * The readable part of a fetched web page: <article>, else <main>, else <body>, without scripts, navigation,
     * headers, footers, forms and asides. Headings are kept as lines starting with #.
     */
    public string function mainText(required string html) {
        var h = arguments.html;
        h = reReplaceNoCase(h, "<(script|style|noscript|svg|template|iframe|form|nav|header|footer|aside)\b[^>]*>[\s\S]*?</\1>", " ", "all");
        h = reReplaceNoCase(h, "<!--[\s\S]*?-->", " ", "all");
        var part = "";
        for (var tag in ["article", "main", "body"]) {
            var m = reMatchNoCase("<#tag#\b[^>]*>[\s\S]*</#tag#>", h);
            if (arrayLen(m)) { part = m[1]; break; }
        }
        if (!len(part)) part = h;
        part = reReplaceNoCase(part, "<h([1-6])[^>]*>", chr(10) & "## ", "all");
        return stripHtml(part);
    }

    public string function titleOf(required string html) {
        var m = reMatchNoCase("<title[^>]*>[\s\S]*?</title>", arguments.html);
        return arrayLen(m) ? stripHtml(m[1]) : "";
    }

    // ---------------------------------------------------------------- dates

    /** The form dates are stored in: yyyy-mm-dd HH:nn:ss, server time, sortable as text on every database. */
    public string function dbDate(any d = now()) {
        if (isSimpleValue(arguments.d) && !len(trim(arguments.d))) return "";
        return dateTimeFormat(arguments.d, "yyyy-mm-dd HH:nn:ss");
    }

    public any function parseDbDate(any s = "") {
        if (isDate(arguments.s)) return arguments.s;
        if (!len(trim(arguments.s))) return "";
        return parseDateTime(arguments.s);
    }

    /** W3C / ISO 8601 with the offset (sitemaps, feeds, schema.org, Open Graph). */
    public string function isoDate(any d) {
        var v = parseDbDate(arguments.d);
        if (!isDate(v)) return "";
        // Dates are stored in the server's time: the offset says which.
        var minutes = -getTimezoneInfo().utcTotalOffset / 60;
        var sign = minutes < 0 ? "-" : "+";
        minutes = abs(minutes);
        return dateTimeFormat(v, "yyyy-mm-dd'T'HH:nn:ss") & sign & numberFormat(int(minutes / 60), "00") & ":" & numberFormat(minutes mod 60, "00");
    }

    public string function rfcDate(any d) {
        var v = parseDbDate(arguments.d);
        if (!isDate(v)) return "";
        var tz = getTimezoneInfo();
        var offset = -tz.utcTotalOffset / 60;
        var sign = offset < 0 ? "-" : "+";
        offset = abs(offset);
        return dateTimeFormat(v, "ddd, dd mmm yyyy HH:nn:ss") & " " & sign & numberFormat(int(offset / 60), "00") & numberFormat(offset mod 60, "00");
    }

    // ---------------------------------------------------------------- tokens and passwords

    public string function randomToken(numeric bytes = 32) {
        var t = "";
        while (len(t) < arguments.bytes * 2) t &= lCase(hash(createUUID() & generateSecretKey("AES") & getTickCount(), "SHA-256"));
        return left(t, arguments.bytes * 2);
    }

    public string function sign(required string value, required string secret) {
        return lCase(hmac(arguments.value, arguments.secret, "HMACSHA256"));
    }

    /** Compares without stopping at the first difference. */
    public boolean function sameText(required string a, required string b) {
        if (len(arguments.a) != len(arguments.b)) return false;
        var diff = 0;
        for (var i = 1; i <= len(arguments.a); i++) diff += asc(mid(arguments.a, i, 1)) == asc(mid(arguments.b, i, 1)) ? 0 : 1;
        return diff == 0;
    }

    /**
     * Stored as dp1$iterations$salt$key: an iterated HMAC-SHA-256 over the password with a random salt, slow on
     * purpose (DotCF has no PBKDF2 or Argon2 function).
     */
    public string function hashPassword(required string password, numeric iterations = 25000) {
        var salt = randomToken(16);
        return "dp1$#arguments.iterations#$#salt#$" & derive(arguments.password, salt, arguments.iterations);
    }

    public boolean function verifyPassword(required string password, required string stored) {
        var parts = listToArray(arguments.stored, "$");
        if (arrayLen(parts) != 4 || parts[1] != "dp1" || !isNumeric(parts[2])) return false;
        return sameText(derive(arguments.password, parts[3], parts[2]), parts[4]);
    }

    private string function derive(required string password, required string salt, required numeric iterations) {
        var k = hmac(arguments.password, arguments.salt, "HMACSHA256");
        for (var i = 2; i <= arguments.iterations; i++) k = hmac(k & arguments.password, arguments.salt, "HMACSHA256");
        return lCase(k);
    }

    // ---------------------------------------------------------------- data

    public any function fromJson(any text = "", any fallback = "") {
        if (!isSimpleValue(arguments.text)) return arguments.text;
        if (!len(trim(arguments.text)) || !isJSON(arguments.text)) return arguments.fallback;
        return deserializeJSON(arguments.text);
    }

    public string function toJson(any value) {
        return serializeJSON(arguments.value);
    }

    /** A query's rows as an array of structs (keys as the columns are named). */
    public array function rows(required query q) {
        var out = [];
        var cols = listToArray(arguments.q.columnList);
        for (var r = 1; r <= arguments.q.recordCount; r++) {
            var row = {};
            for (var c in cols) row[lCase(c)] = arguments.q[c][r];
            arrayAppend(out, row);
        }
        return out;
    }

    public any function firstRow(required query q) {
        var all = rows(arguments.q);
        return arrayLen(all) ? all[1] : javacast("null", "");
    }

    public array function splitList(any value = "", string delimiters = ",") {
        if (isArray(arguments.value)) return arguments.value;
        var out = [];
        for (var item in listToArray(arguments.value, arguments.delimiters)) {
            item = trim(item);
            if (len(item) && !arrayFindNoCase(out, item)) arrayAppend(out, item);
        }
        return out;
    }

    // ---------------------------------------------------------------- request

    /** The visitor's address as DotCF worked it out (behind Cloudflare or a proxy too). */
    public string function clientIp() {
        try {
            var v = dotcf.objects.visitor;
            if (isStruct(v.ip) && structKeyExists(v.ip, "address") && len(v.ip.address)) return v.ip.address;
        } catch (any ignored) {}
        return cgi.remote_addr;
    }

    public boolean function isHttps() {
        return cgi.https == "on" || cgi.server_port_secure == "1";
    }

    public string function requestOrigin() {
        var host = len(cgi.http_host) ? cgi.http_host : cgi.server_name;
        return (isHttps() ? "https://" : "http://") & host;
    }

    public string function queryString(required struct params) {
        var parts = [];
        for (var k in arguments.params) {
            if (!isSimpleValue(arguments.params[k]) || !len(arguments.params[k])) continue;
            arrayAppend(parts, encodeForURL(lCase(k)) & "=" & encodeForURL(arguments.params[k]));
        }
        return arrayToList(parts, "&");
    }

}
