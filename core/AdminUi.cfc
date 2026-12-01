/**
 * Helpers for the administration's pages: who is signed in, the CSRF token, form controls, notices, paging.
 */
component {

    public any function init(required any app) {
        variables.app = arguments.app;
        return this;
    }

    public string function e(any text = "") { return variables.app.util.e(arguments.text); }
    public string function attr(any text = "") { return variables.app.util.attr(arguments.text); }

    // ---------------------------------------------------------------- the session

    public any function user() { return session.dpUser ?: javacast("null", ""); }

    public boolean function can(required string action) {
        var u = user();
        return !isNull(local.u) && variables.app.users.can(u, arguments.action);
    }

    /** Stops with 403 when the signed-in user may not do this. */
    public void function require(required string action) {
        if (can(arguments.action)) return;
        cfheader(statuscode = 403);
        writeOutput('<!doctype html><meta charset="utf-8"><title>Not allowed</title><link rel="stylesheet" href="assets/admin.css"><main class="center-card"><h1>Not allowed</h1><p>Your role does not include this. <a href="index.cfm">Dashboard</a></p></main>');
        abort;
    }

    public string function csrfToken() {
        if (!structKeyExists(session, "dpCsrf")) session.dpCsrf = variables.app.util.randomToken(16);
        return session.dpCsrf;
    }

    public string function csrfField() { return '<input type="hidden" name="_csrf" value="#attr(csrfToken())#">'; }

    public void function requireCsrf(string token = "") {
        if (len(arguments.token) && structKeyExists(session, "dpCsrf") && variables.app.util.sameText(arguments.token, session.dpCsrf)) return;
        cfheader(statuscode = 400);
        writeOutput("The form expired. Go back, reload the page and try again.");
        abort;
    }

    /** A message shown once on the next page. */
    public void function flash(required string message, string type = "good") {
        session.dpFlash = { message: arguments.message, type: arguments.type };
    }

    public string function takeFlash() {
        if (!structKeyExists(session, "dpFlash")) return "";
        var f = session.dpFlash;
        structDelete(session, "dpFlash");
        return notice(f.message, f.type);
    }

    public void function redirect(required string to, string message = "", string type = "good") {
        if (len(arguments.message)) flash(arguments.message, arguments.type);
        location(arguments.to, false, 303);
    }

    // ---------------------------------------------------------------- controls

    public string function notice(required string message, string type = "info") {
        return '<div class="notice notice-#reReplace(arguments.type, '[^a-z]', '', 'all')#" role="#arguments.type == 'bad' ? 'alert' : 'status'#">#arguments.message#</div>';
    }

    public string function field(required string label, required string control, string help = "", string forId = "") {
        return '<div class="field"><label#len(arguments.forId) ? ' for="#arguments.forId#"' : ''#>#e(arguments.label)#</label>#arguments.control#'
            & (len(arguments.help) ? '<p class="help">#arguments.help#</p>' : '') & '</div>';
    }

    public string function input(required string name, any value = "", struct attrs = {}) {
        var a = { type: "text", id: idFor(arguments.name) };
        structAppend(a, arguments.attrs, true);
        return '<input name="#attr(arguments.name)#" value="#attr(arguments.value)#"#attrList(a)#>';
    }

    public string function textarea(required string name, any value = "", struct attrs = {}) {
        var a = { rows: 4, id: idFor(arguments.name) };
        structAppend(a, arguments.attrs, true);
        return '<textarea name="#attr(arguments.name)#"#attrList(a)#>#e(arguments.value)#</textarea>';
    }

    /** options: [{value, label}] or a list of values. */
    public string function select(required string name, required array options, any selected = "", struct attrs = {}) {
        var a = { id: idFor(arguments.name) };
        structAppend(a, arguments.attrs, true);
        var html = '<select name="#attr(arguments.name)#"#attrList(a)#>';
        for (var o in arguments.options) {
            var v = isStruct(o) ? o.value : o;
            var l = isStruct(o) ? o.label : o;
            html &= '<option value="#attr(v)#"#toString(v) == toString(arguments.selected) ? ' selected' : ''#>#e(l)#</option>';
        }
        return html & '</select>';
    }

    /** A switch: the hidden field sends "false" when it is off. */
    public string function toggle(required string name, boolean checked = false, string label = "") {
        var id = idFor(arguments.name);
        return '<label class="switch" for="#id#"><input type="hidden" name="#attr(arguments.name)#" value="false">'
            & '<input type="checkbox" id="#id#" name="#attr(arguments.name)#" value="true"#arguments.checked ? ' checked' : ''#><span class="track"></span>'
            & (len(arguments.label) ? '<span>#e(arguments.label)#</span>' : '') & '</label>';
    }

    /** A media field: the id in a hidden input, a preview, Choose and Remove (admin.js wires it to the picker). */
    public string function mediaField(required string name, numeric value = 0) {
        var m = variables.app.media.get(arguments.value);
        var preview = isNull(local.m) ? "" : '<img src="#attr(variables.app.media.fileUrl(m, 320))#" alt="">';
        return '<div class="media-field" data-media-field><input type="hidden" name="#attr(arguments.name)#" value="#arguments.value#">'
            & '<div class="media-preview">#preview#</div><div class="row"><button type="button" class="btn small" data-choose>Choose image</button>'
            & '<button type="button" class="btn small ghost" data-clear#isNull(local.m) ? ' hidden' : ''#>Remove</button></div></div>';
    }

    /** A control for a theme or plugin setting described in its JSON (type: text, textarea, color, bool, select, number, media). */
    public string function settingControl(required struct def, any value, required string prefix) {
        var name = arguments.prefix & arguments.def.id;
        switch (arguments.def.type ?: "text") {
            case "bool": return toggle(name, arguments.value == true, "");
            case "color": return '<div class="row">' & input(name, arguments.value, { type: "text", pattern: "##[0-9a-fA-F]{3,8}|", placeholder: "##3b5bdb", class: "short" })
                & '<input type="color" value="#attr(reFind('^##[0-9a-fA-F]{6}$', arguments.value) ? arguments.value : '##3b5bdb')#" data-color-for="#idFor(name)#" aria-label="Pick"></div>';
            case "textarea": return textarea(name, arguments.value);
            case "number": return input(name, arguments.value, { type: "number" });
            case "select": return select(name, arguments.def.options ?: [], arguments.value);
            case "media": return mediaField(name, val(arguments.value));
            case "page":
                var pageOpts = [{ value: 0, label: "(none)" }];
                for (var pg in variables.app.content.listPosts({ type: "page", status: "any", perPage: 500 }).items) arrayAppend(pageOpts, { value: pg.id, label: pg.title });
                return select(name, pageOpts, val(arguments.value));
            default: return input(name, arguments.value);
        }
    }

    public string function pager(required numeric page, required numeric pages, required string base) {
        if (arguments.pages <= 1) return "";
        var sep = find("?", arguments.base) ? "&" : "?";
        var html = '<nav class="pager" aria-label="Pages">';
        if (arguments.page > 1) html &= '<a class="btn small ghost" href="#attr(arguments.base & sep & 'page=' & (arguments.page - 1))#">Previous</a>';
        html &= '<span>Page #arguments.page# of #arguments.pages#</span>';
        if (arguments.page < arguments.pages) html &= '<a class="btn small ghost" href="#attr(arguments.base & sep & 'page=' & (arguments.page + 1))#">Next</a>';
        return html & '</nav>';
    }

    /**
     * A column heading that sorts a list: a link to base with sort=key, first in firstDir, then the other way. The column
     * sorted by now is marked (aria-sort and an arrow). hash is added after the query (#attention).
     */
    public string function sortHeader(required string label, required string key, string sort = "", string dir = "asc", string base = "", string firstDir = "asc", string hash = "") {
        var active = arguments.sort == arguments.key;
        var next = active ? (arguments.dir == "desc" ? "asc" : "desc") : arguments.firstDir;
        var href = arguments.base & (find("?", arguments.base) ? "&" : "?") & "sort=" & encodeForURL(arguments.key) & "&dir=" & next & arguments.hash;
        var aria = active ? ' aria-sort="#arguments.dir == 'desc' ? 'descending' : 'ascending'#"' : "";
        var arrow = active ? (arguments.dir == "desc" ? "&##9660;" : "&##9650;") : "";
        return '<th#aria#><a class="sort-link#active ? ' is-active' : ''#" href="#attr(href)#">#e(arguments.label)#<span class="sort-arrow" aria-hidden="true">#arrow#</span></a></th>';
    }

    public string function statusBadge(required struct post) {
        var label = arguments.post.status;
        if (label == "published" && variables.app.router.isFuture(arguments.post)) label = "scheduled";
        return '<span class="badge badge-#label#">#uCase(left(label, 1)) & mid(label, 2, 20)#</span>';
    }

    public string function when(any d) {
        var v = variables.app.util.parseDbDate(arguments.d);
        if (!isDate(v)) return "";
        return dateFormat(v, "mmm d, yyyy") & " " & timeFormat(v, "h:mm tt");
    }

    private string function idFor(required string name) { return "f-" & reReplace(arguments.name, "[^A-Za-z0-9_-]", "-", "all"); }

    private string function attrList(required struct a) {
        var out = "";
        for (var k in arguments.a) {
            var v = arguments.a[k];
            if (isBoolean(v) && !isNumeric(v) && listFind("required,disabled,readonly,autofocus,multiple,checked", lCase(k))) {
                if (v) out &= " " & lCase(k);
            } else {
                out &= " " & lCase(k) & '="' & attr(v) & '"';
            }
        }
        return out;
    }

}
