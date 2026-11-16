/**
 * Forms, designed in Forms in the administration and placed with [form slug="contact"] (or dp.form("contact") in a
 * theme). Submissions post to the page they are on; they are checked, kept as entries, mailed to whoever the form
 * says, and answered with a confirmation (optionally a copy to the sender).
 *
 * Spam protection without anything outside: a signed timestamp (a form sent within a couple of seconds of being shown,
 * or more than a day later, or with a forged token, is refused), a field only robots fill in, and a limit per address
 * per hour.
 */
component {

    variables.fieldTypes = "text,email,tel,url,number,date,textarea,select,radio,checkboxes,checkbox,hidden";

    public any function init(required any app) {
        variables.app = arguments.app;
        return this;
    }

    public void function registerShortcodes() {
        variables.app.hooks.addShortcode("form", this, "scForm");
    }

    public string function scForm(struct attrs = {}) {
        return render(arguments.attrs.slug ?: (arguments.attrs.id ?: ""));
    }

    public array function fieldTypes() { return listToArray(variables.fieldTypes); }

    // ---------------------------------------------------------------- definitions

    public array function list() {
        var out = variables.app.db.rows("SELECT f.*, (SELECT COUNT(*) FROM {form_entries} e WHERE e.form_id = f.id) AS entry_count FROM {forms} f ORDER BY f.title");
        for (var f in out) expand(f);
        return out;
    }

    public any function get(required string slugOrId) {
        var f = isNumeric(arguments.slugOrId)
            ? variables.app.db.row("SELECT * FROM {forms} WHERE id = :id", { id: { value: arguments.slugOrId, cfsqltype: "integer" } })
            : variables.app.db.row("SELECT * FROM {forms} WHERE slug = :s", { s: lCase(arguments.slugOrId) });
        if (!isNull(local.f)) expand(f);
        return isNull(local.f) ? javacast("null", "") : f;
    }

    public struct function defaultSettings() {
        return { submitLabel: "Send", successMessage: "Thank you, your message was sent.", redirect: "", notify: "", subject: "New {form} entry on {site}",
                 store: true, honeypot: true, minSeconds: 3, confirmEmail: false, confirmSubject: "We received your message", confirmMessage: "Thank you for getting in touch. We'll reply soon." };
    }

    public numeric function save(required struct input) {
        var util = variables.app.util;
        var id = val(arguments.input.id ?: 0);
        var title = trim(arguments.input.title ?: "");
        if (!len(title)) throw(type = "DotCFPress.Invalid", message = "Give the form a title");
        var fields = util.fromJson(arguments.input.fields ?: "[]", []);
        if (!isArray(fields)) fields = [];
        var clean = [];
        var names = {};
        for (var f in fields) {
            if (!isStruct(f)) continue;
            var type = listFind(variables.fieldTypes, f.type ?: "") ? f.type : "text";
            var name = util.slugify(len(trim(f.name ?: "")) ? f.name : (f.label ?: "field"), 40);
            name = replace(name, "-", "_", "all");
            if (left(name, 3) == "dp_") name = "f_" & name;
            while (structKeyExists(names, name)) name &= "_2";
            names[name] = true;
            arrayAppend(clean, {
                name: name, label: trim(f.label ?: name), type: type, required: (f.required ?: false) == true,
                placeholder: trim(f.placeholder ?: ""), help: trim(f.help ?: ""), width: (f.width ?: "full") == "half" ? "half" : "full",
                options: util.splitList(f.options ?: [], chr(10) & ","), maxLength: val(f.maxLength ?: 0), value: f.value ?: ""
            });
        }
        var settings = defaultSettings();
        structAppend(settings, util.fromJson(arguments.input.settings ?: "{}", {}), true);
        var slug = util.slugify(len(trim(arguments.input.slug ?: "")) ? arguments.input.slug : title, 60);
        var candidate = slug;
        var n = 1;
        while (variables.app.db.scalar("SELECT COUNT(*) FROM {forms} WHERE slug = :s AND id <> :id", { s: candidate, id: { value: id, cfsqltype: "integer" } }, 0) > 0) {
            n++;
            candidate = slug & "-" & n;
        }
        var data = { title: title, slug: candidate, fields: serializeJSON(clean), settings: serializeJSON(settings), updated_at: util.dbDate() };
        if (id > 0) { variables.app.db.update("forms", id, data); return id; }
        data.created_at = data.updated_at;
        return variables.app.db.insert("forms", data);
    }

    /** A field with its keys spelled one way, whatever case it was stored in. */
    public struct function normalizeField(required struct x) {
        return {
            "name": arguments.x.name ?: "", "label": arguments.x.label ?: "", "type": arguments.x.type ?: "text",
            "required": (arguments.x.required ?: false) == true, "placeholder": arguments.x.placeholder ?: "", "help": arguments.x.help ?: "",
            "width": arguments.x.width ?: "full", "options": arguments.x.options ?: [], "maxLength": val(arguments.x.maxLength ?: 0), "value": arguments.x.value ?: ""
        };
    }

    public void function delete(required numeric id) {
        variables.app.db.query("DELETE FROM {form_entries} WHERE form_id = :id", { id: { value: arguments.id, cfsqltype: "integer" } });
        variables.app.db.delete("forms", arguments.id);
    }

    private void function expand(required struct f) {
        var raw = variables.app.util.fromJson(arguments.f.fields, []);
        arguments.f.fields = isArray(raw) ? arrayMap(raw, function(x) { return normalizeField(x); }) : [];
        var s = defaultSettings();
        structAppend(s, variables.app.util.fromJson(arguments.f.settings, {}), true);
        arguments.f.settings = s;
    }

    // ---------------------------------------------------------------- entries

    public struct function entries(required numeric formId, numeric page = 1, numeric perPage = 50) {
        var params = { id: { value: arguments.formId, cfsqltype: "integer" } };
        var total = val(variables.app.db.scalar("SELECT COUNT(*) FROM {form_entries} WHERE form_id = :id", params, 0));
        params.limit = { value: arguments.perPage, cfsqltype: "integer" };
        params.offset = { value: (max(1, arguments.page) - 1) * arguments.perPage, cfsqltype: "integer" };
        var items = variables.app.db.rows("SELECT * FROM {form_entries} WHERE form_id = :id ORDER BY created_at DESC, id DESC LIMIT :limit OFFSET :offset", params);
        for (var e in items) e.data = variables.app.util.fromJson(e.data, {});
        return { items: items, total: total, pages: max(1, ceiling(total / arguments.perPage)) };
    }

    public void function deleteEntry(required numeric id) { variables.app.db.delete("form_entries", arguments.id); }

    /** Every entry of a form as CSV (Excel opens it as UTF-8 thanks to the byte order mark). */
    public string function csv(required numeric formId) {
        var f = get(arguments.formId);
        var cols = arrayMap(f.fields, function(x) { return x.name; });
        var esc = function(v) {
            var s = isSimpleValue(v) ? toString(v) : arrayToList(v, "; ");
            // Cells starting with = + - @ are text, not formulas, in a spreadsheet.
            if (reFind("^[=+\-@]", s)) s = "'" & s;
            return """" & replace(s, """", """""", "all") & """";
        };
        var lines = [arrayToList(arrayMap(["date", "ip", "page"], esc)) & "," & arrayToList(arrayMap(f.fields, function(x) { return esc(x.label); }))];
        for (var e in variables.app.db.rows("SELECT * FROM {form_entries} WHERE form_id = :id ORDER BY created_at", { id: { value: arguments.formId, cfsqltype: "integer" } })) {
            var data = variables.app.util.fromJson(e.data, {});
            var row = [esc(e.created_at), esc(e.ip), esc(e.page)];
            for (var c in cols) arrayAppend(row, esc(data[c] ?: ""));
            arrayAppend(lines, arrayToList(row));
        }
        return chr(65279) & arrayToList(lines, chr(13) & chr(10));
    }

    // ---------------------------------------------------------------- showing

    public string function render(required string slug) {
        var app = variables.app;
        var util = app.util;
        var f = get(arguments.slug);
        if (isNull(local.f)) return "";
        var fields = app.hooks.applyFilters("form_fields", f.fields, { form: f });
        var allState = request.dpFormState ?: {};
        var state = structKeyExists(allState, f.slug) ? allState[f.slug] : {};
        var values = state.values ?: {};
        var errors = state.errors ?: {};
        var anchor = "dp-form-" & f.slug;
        if ((url.dp_sent ?: "") == f.slug) {
            return '<div class="dp-form-done" id="#anchor#" role="status"><p>#util.e(f.settings.successMessage)#</p></div>';
        }
        var ts = getTickCount();
        var token = ts & "." & util.sign(f.slug & "|" & ts, app.options.get("system.secret", "dotcfpress"));
        var html = '<form class="dp-form" id="#anchor#" method="post" action="##' & anchor & '" accept-charset="utf-8">'
            & '<input type="hidden" name="dp_form" value="#util.attr(f.slug)#"><input type="hidden" name="dp_token" value="#util.attr(token)#">';
        if (!structIsEmpty(errors)) {
            html &= '<div class="dp-form-errors" role="alert"><p>' & util.e(state.message ?: "Please check the fields marked below.") & '</p></div>';
        }
        if (f.settings.honeypot) {
            html &= '<div class="dp-hp" aria-hidden="true"><label>Leave this empty <input type="text" name="dp_website" tabindex="-1" autocomplete="off"></label></div>';
        }
        html &= '<div class="dp-form-fields">';
        for (var x in fields) html &= field(x, f.slug, values, errors);
        html &= '</div><div class="dp-form-actions"><button type="submit" class="dp-button dp-button-primary">#util.e(f.settings.submitLabel)#</button></div></form>';
        return html;
    }

    private string function field(required struct x, required string formSlug, required struct values, required struct errors) {
        var util = variables.app.util;
        var id = "f-" & arguments.formSlug & "-" & arguments.x.name;
        var v = arguments.values[arguments.x.name] ?: arguments.x.value;
        var err = arguments.errors[arguments.x.name] ?: "";
        var req = arguments.x.required ? " required" : "";
        var described = [];
        if (len(arguments.x.help)) arrayAppend(described, id & "-help");
        if (len(err)) arrayAppend(described, id & "-error");
        var aria = (arrayLen(described) ? ' aria-describedby="#arrayToList(described, ' ')#"' : '') & (len(err) ? ' aria-invalid="true"' : '');
        var star = arguments.x.required ? ' <span class="dp-required" aria-hidden="true">*</span>' : '';
        var label = '<label for="#id#">#util.e(arguments.x.label)##star#</label>';
        var control = "";
        var ml = arguments.x.maxLength > 0 ? ' maxlength="#arguments.x.maxLength#"' : '';
        var ph = len(arguments.x.placeholder) ? ' placeholder="#util.attr(arguments.x.placeholder)#"' : '';
        switch (arguments.x.type) {
            case "hidden":
                return '<input type="hidden" name="#arguments.x.name#" value="#util.attr(v)#">';
            case "textarea":
                control = '<textarea id="#id#" name="#arguments.x.name#" rows="6"#req##ml##ph##aria#>#util.e(v)#</textarea>';
                break;
            case "select":
                control = '<select id="#id#" name="#arguments.x.name#"#req##aria#><option value="">#util.e(len(arguments.x.placeholder) ? arguments.x.placeholder : "Choose…")#</option>';
                for (var o in arguments.x.options) control &= '<option#o == v ? " selected" : ""#>#util.e(o)#</option>';
                control &= '</select>';
                break;
            case "radio":
            case "checkboxes":
                var type = arguments.x.type == "radio" ? "radio" : "checkbox";
                var chosen = isArray(v) ? v : util.splitList(v);
                control = '<fieldset class="dp-choices"#aria#><legend>#util.e(arguments.x.label)##star#</legend>';
                var i = 0;
                for (var o in arguments.x.options) {
                    i++;
                    control &= '<label class="dp-choice"><input type="#type#" name="#arguments.x.name#" value="#util.attr(o)#"#arrayFindNoCase(chosen, o) ? " checked" : ""##type == "radio" ? req : ""#> #util.e(o)#</label>';
                }
                control &= '</fieldset>';
                label = "";
                break;
            case "checkbox":
                control = '<label class="dp-choice"><input type="checkbox" id="#id#" name="#arguments.x.name#" value="yes"#v == "yes" ? " checked" : ""##req##aria#> #util.e(arguments.x.label)##star#</label>';
                label = "";
                break;
            default:
                var inputType = listFind("email,tel,url,number,date", arguments.x.type) ? arguments.x.type : "text";
                var auto = { email: "email", tel: "tel", url: "url" };
                var ac = structKeyExists(auto, arguments.x.type) ? ' autocomplete="#auto[arguments.x.type]#"' : (reFindNoCase("name", arguments.x.name) ? ' autocomplete="name"' : '');
                control = '<input type="#inputType#" id="#id#" name="#arguments.x.name#" value="#util.attr(v)#"#req##ml##ph##ac##aria#>';
        }
        return '<div class="dp-field dp-field-#arguments.x.type# dp-w-#arguments.x.width##len(err) ? " has-error" : ""#">' & label & control
            & (len(arguments.x.help) ? '<p class="dp-help" id="#id#-help">#util.e(arguments.x.help)#</p>' : '')
            & (len(err) ? '<p class="dp-error" id="#id#-error">#util.e(err)#</p>' : '') & '</div>';
    }

    // ---------------------------------------------------------------- receiving

    /** {ok, slug, errors, values, message, redirect} for a posted form. */
    public struct function handleSubmission(required struct posted, string path = "/") {
        var app = variables.app;
        var util = app.util;
        var slug = lCase(trim(arguments.posted.dp_form ?: ""));
        var out = { ok: false, slug: slug, errors: {}, values: {}, message: "", redirect: "" };
        var f = get(slug);
        if (isNull(local.f)) { out.message = "This form no longer exists."; out.errors._form = out.message; return out; }

        // Robots: the hidden field, a token that is forged, too fresh or too old.
        var token = listToArray(arguments.posted.dp_token ?: "", ".");
        var tokenOk = arrayLen(token) == 2 && isNumeric(token[1])
            && util.sameText(util.sign(slug & "|" & token[1], app.options.get("system.secret", "dotcfpress")), token[2]);
        var age = tokenOk ? (getTickCount() - token[1]) / 1000 : -1;
        var robot = (f.settings.honeypot && len(arguments.posted.dp_website ?: ""))
            || !tokenOk || age < val(f.settings.minSeconds) || age > 86400;
        var limitKey = "dp-form-" & hash(slug & util.clientIp());
        var sent = cacheGet(limitKey) ?: 0;
        if (robot) {
            out.message = "Your message could not be sent. Please wait a moment and try again.";
            out.errors._form = out.message;
            return out;
        }
        if (sent >= val(app.options.get("forms.rateLimitPerHour", 10))) {
            out.message = "You have sent this form several times already. Please try again later.";
            out.errors._form = out.message;
            return out;
        }

        var replyTo = "";
        for (var x in f.fields) {
            var raw = arguments.posted[x.name] ?: "";
            var v = isSimpleValue(raw) ? trim(raw) : raw;
            if (x.type == "checkboxes") v = util.splitList(v);
            if (x.maxLength > 0 && isSimpleValue(v) && len(v) > x.maxLength) v = left(v, x.maxLength);
            if (isSimpleValue(v) && len(v) > 20000) v = left(v, 20000);
            out.values[x.name] = v;
            var empty = isArray(v) ? !arrayLen(v) : !len(v);
            if (x.required && empty) { out.errors[x.name] = "Please fill in " & x.label & "."; continue; }
            if (empty) continue;
            switch (x.type) {
                case "email":
                    if (!isValid("email", v)) out.errors[x.name] = "Enter a valid email address.";
                    else if (!len(replyTo)) replyTo = v;
                    break;
                case "url": if (!reFindNoCase("^https?://[^\s]+\.[^\s]+$", v)) out.errors[x.name] = "Enter an address starting with https://."; break;
                case "number": if (!isNumeric(v)) out.errors[x.name] = "Enter a number."; break;
                case "date": if (!isDate(v)) out.errors[x.name] = "Enter a date."; break;
                case "tel": if (!reFind("^[0-9 ()+.\-]{5,25}$", v)) out.errors[x.name] = "Enter a phone number."; break;
                case "select": case "radio":
                    if (!arrayFindNoCase(x.options, v)) out.errors[x.name] = "Choose one of the options.";
                    break;
                case "checkboxes":
                    for (var c in v) if (!arrayFindNoCase(x.options, c)) out.errors[x.name] = "Choose from the options.";
                    break;
            }
        }
        out.errors = app.hooks.applyFilters("form_validate", out.errors, { form: f, values: out.values });
        if (!structIsEmpty(out.errors)) {
            out.message = "Please check the fields marked below.";
            return out;
        }

        cachePut(limitKey, sent + 1, createTimeSpan(0, 1, 0, 0));
        var page = left(app.router.link(arguments.path), 500);
        if (f.settings.store) {
            app.db.insert("form_entries", { form_id: f.id, data: serializeJSON(out.values), ip: util.clientIp(), user_agent: left(cgi.http_user_agent, 500),
                page: page, status: "new", created_at: util.dbDate() });
        }
        var rows = [];
        for (var x in f.fields) if (x.type != "hidden") arrayAppend(rows, { label: x.label, value: isArray(out.values[x.name] ?: "") ? arrayToList(out.values[x.name], ", ") : (out.values[x.name] ?: "") });
        var site = app.options.get("site.title");
        if (len(trim(f.settings.notify))) {
            var subject = replaceList(f.settings.subject, "{form},{site}", "#f.title#,#site#");
            app.mailer.send(f.settings.notify, subject, app.mailer.table(f.title, rows, "Sent from " & app.siteUrl() & page & " by " & util.clientIp()), replyTo);
        }
        if (f.settings.confirmEmail && len(replyTo)) {
            app.mailer.send(replyTo, f.settings.confirmSubject, '<p>' & util.e(f.settings.confirmMessage) & '</p>' & app.mailer.table("What you sent", rows));
        }
        app.hooks.doAction("form_submitted", { form: f, values: out.values });
        out.ok = true;
        out.message = f.settings.successMessage;
        out.redirect = len(trim(f.settings.redirect)) && !reFindNoCase("^\s*javascript:", f.settings.redirect)
            ? trim(f.settings.redirect)
            : page & (find("?", page) ? "&" : "?") & "dp_sent=" & encodeForURL(slug) & "##dp-form-" & slug;
        return out;
    }

}
