/**
 * Actions, filters and shortcodes: how themes and plugins change DotCFPress without editing it.
 *
 *   hooks.addAction("head", this, "printStyles");          // run at a point
 *   hooks.addFilter("the_content", this, "addCallout", 20); // change a value on its way through
 *   hooks.addShortcode("note", this, "renderNote");         // [note type="tip"]…[/note] in content
 *
 * A handler is a component and the name of one of its public methods; lower priority runs first (default 10).
 */
component {

    public any function init() {
        variables.actions = {};
        variables.filters = {};
        variables.shortcodes = {};
        return this;
    }

    public void function addAction(required string name, required any target, required string method, numeric priority = 10) {
        add(variables.actions, arguments.name, arguments.target, arguments.method, arguments.priority);
    }

    public void function addFilter(required string name, required any target, required string method, numeric priority = 10) {
        add(variables.filters, arguments.name, arguments.target, arguments.method, arguments.priority);
    }

    public void function addShortcode(required string tag, required any target, required string method) {
        variables.shortcodes[lCase(arguments.tag)] = { target: arguments.target, method: arguments.method };
    }

    public boolean function hasAction(required string name) { return structKeyExists(variables.actions, lCase(arguments.name)); }
    public boolean function hasFilter(required string name) { return structKeyExists(variables.filters, lCase(arguments.name)); }
    public boolean function hasShortcode(required string tag) { return structKeyExists(variables.shortcodes, lCase(arguments.tag)); }

    /** Runs every handler of an action; what they write goes to the page. */
    public void function doAction(required string name, struct args = {}) {
        for (var h in handlers(variables.actions, arguments.name)) invoke(h.target, h.method, arguments.args);
    }

    /** Output of an action as a string (for templates that place it). */
    public string function capture(required string name, struct args = {}) {
        savecontent variable="local.out" {
            doAction(arguments.name, arguments.args);
        }
        return local.out;
    }

    /** Passes value through every handler of a filter; each gets {value, ...args} and returns the new value. */
    public any function applyFilters(required string name, any value, struct args = {}) {
        var v = arguments.value;
        for (var h in handlers(variables.filters, arguments.name)) {
            var a = duplicate(arguments.args);
            a.value = v;
            var result = invoke(h.target, h.method, a);
            if (!isNull(local.result)) v = result;
        }
        return v;
    }

    /**
     * Replaces [tag attr="x"] and [tag]inner[/tag] in content with what the shortcode's handler returns
     * (it gets {attrs, content, tag}). Unknown tags are left as written.
     */
    public string function doShortcodes(required string content) {
        if (structIsEmpty(variables.shortcodes) || !find("[", arguments.content)) return arguments.content;
        var out = arguments.content;
        for (var tag in variables.shortcodes) {
            var pos = 1;
            while (true) {
                var m = reFindNoCase("\[#tag#(\s[^\]]*)?\]", out, pos, true);
                if (m.pos[1] == 0) break;
                var openEnd = m.pos[1] + m.len[1];
                var attrText = m.len[2] > 0 ? mid(out, m.pos[2], m.len[2]) : "";
                var inner = "";
                var whole = m.len[1];
                var close = findNoCase("[/#tag#]", out, openEnd);
                var nextOpen = reFindNoCase("\[#tag#(\s|\])", out, openEnd);
                if (close > 0 && (nextOpen == 0 || close < nextOpen)) {
                    inner = mid(out, openEnd, close - openEnd);
                    whole = close + len("[/#tag#]") - m.pos[1];
                }
                var h = variables.shortcodes[tag];
                var html = invoke(h.target, h.method, { attrs: parseAttributes(attrText), content: inner, tag: tag });
                html = isNull(local.html) ? "" : toString(html);
                // left(…, 0) is an error: a shortcode at the very start has nothing before it.
                out = (m.pos[1] > 1 ? left(out, m.pos[1] - 1) : "") & html & mid(out, m.pos[1] + whole, len(out));
                pos = m.pos[1] + len(html);
                if (pos > len(out)) break;
            }
        }
        return out;
    }

    /** key="value" key='value' key=value flag → struct (keys lower case). */
    public struct function parseAttributes(required string text) {
        var attrs = {};
        var matches = reMatch("[A-Za-z_][A-Za-z0-9_-]*\s*=\s*(""[^""]*""|'[^']*'|[^\s""']+)|[A-Za-z_][A-Za-z0-9_-]*", arguments.text);
        for (var m in matches) {
            var eq = find("=", m);
            if (eq == 0) { attrs[lCase(trim(m))] = true; continue; }
            var key = lCase(trim(left(m, eq - 1)));
            var v = trim(mid(m, eq + 1, len(m)));
            if (len(v) >= 2 && (left(v, 1) == """" || left(v, 1) == "'")) v = mid(v, 2, len(v) - 2);
            attrs[key] = v;
        }
        return attrs;
    }

    private void function add(required struct registry, required string name, required any target, required string method, required numeric priority) {
        var key = lCase(arguments.name);
        if (!structKeyExists(arguments.registry, key)) arguments.registry[key] = [];
        var list = arguments.registry[key];
        arrayAppend(list, { target: arguments.target, method: arguments.method, priority: arguments.priority, order: arrayLen(list) });
        arraySort(list, function(a, b) {
            if (a.priority != b.priority) return a.priority < b.priority ? -1 : 1;
            return a.order < b.order ? -1 : (a.order > b.order ? 1 : 0);
        });
    }

    private array function handlers(required struct registry, required string name) {
        var key = lCase(arguments.name);
        return structKeyExists(arguments.registry, key) ? arguments.registry[key] : [];
    }

}
