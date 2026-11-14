/**
 * Reads a WordPress database from a MySQL dump (.sql, from mysqldump, phpMyAdmin or Navicat) without a MySQL server:
 * it streams the file and returns the rows of the tables asked for, with PHP-serialized values decoded on request.
 *
 *   var dump = new core.WpDump("C:\backup\site.sql");
 *   dump.prefix();                         // "wp_", or the prefix that holds the options table
 *   var t = dump.tables(["posts", "postmeta"]);  // { posts: [ {ID: 1, post_title: "..."} ], postmeta: [...] }
 *   dump.unserialize(row.option_value);
 */
component {

    /** path: the dump (none: only unserialize() is used). */
    public any function init(string path = "") {
        if (len(arguments.path) && !fileExists(arguments.path)) throw(type = "DotCFPress.Import", message = "The dump file is not there: #arguments.path#");
        variables.path = arguments.path;
        variables.columns = [:];
        variables.prefixCache = [];
        return this;
    }

    /** The table prefixes in the dump that have a full WordPress set (options, posts, postmeta), most rows first. */
    public array function prefixes() {
        if (arrayLen(variables.prefixCache)) return variables.prefixCache;
        var names = [:];
        var counts = [:];
        var f = fileOpen(variables.path, "read", "utf-8");
        try {
            while (!fileIsEOF(f)) {
                var line = fileReadLine(f);
                if (left(line, 13) == "CREATE TABLE ") {
                    var m = reMatch("^CREATE TABLE (IF NOT EXISTS )?`([^`]+)`", line);
                    if (arrayLen(m)) names[reReplace(m[1], "^CREATE TABLE (IF NOT EXISTS )?`([^`]+)`.*$", "\2")] = true;
                } else if (left(line, 13) == "INSERT INTO `") {
                    var t = listFirst(mid(line, 14, 200), "`");
                    if (right(t, 5) == "posts") counts[t] = (counts[t] ?: 0) + 1;
                }
            }
        } finally { fileClose(f); }
        var found = [];
        for (var n in names) {
            if (right(n, 7) == "options") {
                var p = left(n, len(n) - 7);
                if (structKeyExists(names, p & "posts") && structKeyExists(names, p & "postmeta"))
                    arrayAppend(found, { prefix: p, rows: counts[p & "posts"] ?: 0 });
            }
        }
        arraySort(found, function(a, b) { return b.rows - a.rows; });
        variables.prefixCache = arrayMap(found, function(x) { return x.prefix; });
        return variables.prefixCache;
    }

    /** The prefix of the WordPress install with the most posts. */
    public string function prefix() {
        var all = prefixes();
        if (!arrayLen(all)) throw(type = "DotCFPress.Import", message = "No WordPress tables (options, posts, postmeta) were found in the dump.");
        return all[1];
    }

    /**
     * The rows of the named tables (without the prefix), as arrays of structs keyed by column name. filter is an
     * optional function(table, row) returning false to skip a row, so big tables need not be held whole.
     */
    public struct function tables(required array names, string prefix = "", any filter = "") {
        var p = len(arguments.prefix) ? arguments.prefix : prefix();
        var want = [:];
        var out = [:];
        for (var n in arguments.names) { want[p & n] = n; out[n] = []; }
        var f = fileOpen(variables.path, "read", "utf-8");
        var current = "";
        var cols = [];
        try {
            while (!fileIsEOF(f)) {
                var line = fileReadLine(f);
                if (left(line, 13) == "CREATE TABLE ") {
                    current = reReplace(line, "^CREATE TABLE (IF NOT EXISTS )?`([^`]+)`.*$", "\2");
                    cols = [];
                    if (structKeyExists(want, current)) {
                        // Column names follow, one per line, until the closing ")".
                        while (!fileIsEOF(f)) {
                            var c = trim(fileReadLine(f));
                            if (left(c, 1) == ")") break;
                            if (left(c, 1) == "`") arrayAppend(cols, listFirst(mid(c, 2, 200), "`"));
                        }
                        variables.columns[current] = cols;
                    }
                    continue;
                }
                if (left(line, 13) != "INSERT INTO `") continue;
                var table = listFirst(mid(line, 14, 200), "`");
                if (!structKeyExists(want, table)) continue;
                // A statement may run over several lines (strings hold raw newlines in some dumps).
                while (!statementEnds(line) && !fileIsEOF(f)) line &= chr(10) & fileReadLine(f);
                var names = variables.columns[table] ?: [];
                var start = find(" VALUES ", line);
                if (!start) start = find(" VALUES(", line);
                // INSERT INTO `t` (`a`, `b`) VALUES ... names its columns itself.
                var head = left(line, start);
                if (find("(", head)) names = arrayMap(reMatch("`[^`]+`", mid(head, find("(", head), len(head))), function(x) { return mid(x, 2, len(x) - 2); });
                var key = want[table];
                for (var values in rowsOf(line, start + 7)) {
                    var row = [:];
                    for (var i = 1; i <= arrayLen(values); i++) row[i <= arrayLen(names) ? names[i] : "c" & i] = values[i];
                    if (isCustomFunction(arguments.filter) || isClosure(arguments.filter)) { if (!arguments.filter(key, row)) continue; }
                    arrayAppend(out[key], row);
                }
            }
        } finally { fileClose(f); }
        return out;
    }

    /** True when an INSERT statement is complete: it ends with ";" outside a string. */
    private boolean function statementEnds(required string s) {
        if (right(rTrim(arguments.s), 1) != ";") return false;
        // Count unescaped quotes: an odd number means the ";" is inside a string.
        var quotes = 0;
        var i = 1;
        var n = len(arguments.s);
        while (i <= n) {
            var at = reFind("[\\']", arguments.s, i);
            if (!at) break;
            if (mid(arguments.s, at, 1) == "\") { i = at + 2; continue; }
            quotes++;
            i = at + 1;
        }
        return quotes mod 2 == 0;
    }

    /** The value tuples of an INSERT statement, from position pos (just after VALUES). */
    private array function rowsOf(required string s, required numeric pos) {
        var rows = [];
        var n = len(arguments.s);
        var i = arguments.pos;
        var row = [];
        var inRow = false;
        while (i <= n) {
            var ch = mid(arguments.s, i, 1);
            if (ch == "(" && !inRow) { inRow = true; row = []; i++; continue; }
            if (!inRow) { i++; continue; }
            if (ch == " " || ch == "," || ch == chr(10) || ch == chr(13)) { i++; continue; }
            if (ch == ")") { arrayAppend(rows, row); inRow = false; i++; continue; }
            if (ch == "'") {
                // A string: copy runs up to the next backslash or quote.
                var buf = [];
                i++;
                while (i <= n) {
                    var at = reFind("[\\']", arguments.s, i);
                    if (!at) { arrayAppend(buf, mid(arguments.s, i, n - i + 1)); i = n + 1; break; }
                    if (at > i) arrayAppend(buf, mid(arguments.s, i, at - i));
                    var c = mid(arguments.s, at, 1);
                    if (c == "'") {
                        if (mid(arguments.s, at + 1, 1) == "'") { arrayAppend(buf, "'"); i = at + 2; continue; }
                        i = at + 1;
                        break;
                    }
                    var e = mid(arguments.s, at + 1, 1);
                    switch (e) {
                        case "n": arrayAppend(buf, chr(10)); break;
                        case "r": arrayAppend(buf, chr(13)); break;
                        case "t": arrayAppend(buf, chr(9)); break;
                        case "0": break;
                        case "Z": arrayAppend(buf, chr(26)); break;
                        default: arrayAppend(buf, e);
                    }
                    i = at + 2;
                }
                arrayAppend(row, arrayToList(buf, ""));
                continue;
            }
            // NULL or a number: up to the next comma or closing bracket.
            var stop = reFind("[,)]", arguments.s, i);
            if (!stop) stop = n + 1;
            var raw = trim(mid(arguments.s, i, stop - i));
            if (raw == "NULL") arrayAppend(row, javacast("null", ""));
            else arrayAppend(row, raw);
            i = stop;
        }
        return rows;
    }

    /** Decodes a PHP-serialized value (arrays become structs or arrays, objects structs); anything else comes back as it is. */
    public any function unserialize(any value) {
        if (isNull(arguments.value) || !isSimpleValue(arguments.value)) return arguments.value ?: "";
        var s = arguments.value;
        if (!reFind("^(a|O|s|i|d|b|N):", s)) return s;
        try {
            var state = { pos: 1 };
            return readValue(s, state);
        } catch (any e) {
            return s;
        }
    }

    private any function readValue(required string s, required struct state) {
        var t = mid(arguments.s, arguments.state.pos, 1);
        switch (t) {
            case "N":
                arguments.state.pos += 2;
                return "";
            case "b": case "i": case "d":
                var semi = find(";", arguments.s, arguments.state.pos);
                var v = mid(arguments.s, arguments.state.pos + 2, semi - arguments.state.pos - 2);
                arguments.state.pos = semi + 1;
                return t == "b" ? v == "1" : v;
            case "s":
                var colon = find(":", arguments.s, arguments.state.pos + 2);
                var bytes = val(mid(arguments.s, arguments.state.pos + 2, colon - arguments.state.pos - 2));
                var start = colon + 2;
                // The length is in UTF-8 bytes; take characters until that many bytes are covered.
                var str = mid(arguments.s, start, bytes);
                var have = len(charsetDecode(str, "utf-8"));
                while (have > bytes && len(str)) { str = left(str, len(str) - 1); have = len(charsetDecode(str, "utf-8")); }
                arguments.state.pos = start + len(str) + 2;
                return str;
            case "a": case "O":
                // a:2:{...}   O:8:"stdClass":2:{...}
                var countStart = arguments.state.pos + 2;
                if (t == "O") {
                    var q = find(":", arguments.s, arguments.state.pos + 2);
                    var nameLen = val(mid(arguments.s, arguments.state.pos + 2, q - arguments.state.pos - 2));
                    countStart = q + nameLen + 4;
                }
                var open = find("{", arguments.s, countStart);
                var count = val(mid(arguments.s, countStart, open - countStart - 1));
                arguments.state.pos = open + 1;
                var out = [:];
                var list = true;
                for (var i = 0; i < count; i++) {
                    var k = readValue(arguments.s, arguments.state);
                    var v2 = readValue(arguments.s, arguments.state);
                    if (!isNumeric(k) || find(".", k)) list = false;
                    out[k] = v2;
                }
                arguments.state.pos++; // }
                if (list && t == "a") {
                    var arr = [];
                    for (var key in out) arrayAppend(arr, out[key]);
                    return arr;
                }
                return out;
        }
        throw(type = "DotCFPress.Import", message = "Unexpected serialized value at #arguments.state.pos#");
    }

}
