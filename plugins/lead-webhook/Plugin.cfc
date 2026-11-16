/**
 * Lead webhook: a POST to the address in the settings (JSON or a form) is mailed as a table and kept as an entry of a
 * form. Google Ads lead forms send {"user_column_data": [{"column_name": "Full Name", "string_value": "…"}], …,
 * "google_key": "…"}; their fields come out as the rows. Answers 200 with an empty body, as webhooks expect.
 *
 *   action  template_redirect  takes the post to its address and ends the request
 */
component extends="core.PluginBase" {

    public void function register(required any hooks) {
        arguments.hooks.addAction("template_redirect", this, "receive");
    }

    public void function receive(struct route = {}) {
        var path = trim(setting("path") ?: "");
        if (!len(path) || cgi.request_method != "POST") return;
        if (left(path, 1) != "/") path = "/" & path;
        var asked = "/" & reReplace(arguments.route.path ?: "", "^/+", "");
        if (lCase(reReplace(asked, "/+$", "")) != lCase(reReplace(path, "/+$", ""))) return;

        var raw = toString(getHttpRequestData().content);
        var data = isJSON(raw) ? deserializeJSON(raw) : (structCount(form) ? duplicate(form) : { body: raw });
        if (!isStruct(data)) data = { body: raw };
        var key = trim(setting("key") ?: "");
        if (len(key) && (data.google_key ?: (url.key ?: "")) != key) {
            cfheader(statuscode = 403);
            cfcontent(type = "text/plain; charset=utf-8", reset = true);
            writeOutput("Forbidden");
            abort;
        }
        var rows = rowsOf(data);
        store(rows);
        var to = trim(setting("recipient") ?: "");
        if (len(to)) {
            try {
                var app = variables.app;
                app.mailer.send(to, len(trim(setting("subject") ?: "")) ? setting("subject") : "New lead", app.mailer.table(setting("subject") ?: "New lead", rows, "Received at " & app.siteUrl() & path));
            } catch (any e) {
                cflog(file = "dotcfpress", type = "error", text = "Lead webhook: the mail failed: #e.message#");
            }
        }
        cfcontent(type = "text/plain; charset=utf-8", reset = true);
        abort;
    }

    /** [{label, value}]: a Google lead's columns, else the posted fields. */
    private array function rowsOf(required struct data) {
        var rows = [];
        if (isArray(arguments.data.user_column_data ?: "")) {
            for (var c in arguments.data.user_column_data) {
                if (!isStruct(c)) continue;
                var label = len(c.column_name ?: "") ? c.column_name : reReplace(lCase(c.column_id ?: "field"), "_", " ", "all");
                arrayAppend(rows, { label: label, value: c.string_value ?: "" });
            }
            for (var k in ["campaign_id", "adgroup_id", "form_id", "gcl_id", "lead_id", "is_test"]) if (len(toString(arguments.data[k] ?: ""))) arrayAppend(rows, { label: k, value: toString(arguments.data[k]) });
            return rows;
        }
        for (var key in arguments.data) {
            if (lCase(key) == "google_key" || lCase(key) == "fieldnames") continue;
            var v = arguments.data[key];
            arrayAppend(rows, { label: key, value: isSimpleValue(v) ? v : serializeJSON(v) });
        }
        return rows;
    }

    /** Kept with the entries of the form in the settings (made when there is none). */
    private void function store(required array rows) {
        var slug = trim(setting("form") ?: "");
        if (!len(slug)) return;
        var app = variables.app;
        try {
            var f = app.forms.get(slug);
            if (isNull(local.f)) f = app.forms.get(app.forms.save({ title: "Leads", slug: slug, fields: "[]", settings: serializeJSON({ store: true }) }));
            var values = [:];
            for (var r in arguments.rows) values[r.label] = r.value;
            app.db.insert("form_entries", { form_id: f.id, data: serializeJSON(values), ip: app.util.clientIp(), user_agent: left(cgi.http_user_agent, 500),
                page: left(trim(setting("path") ?: ""), 500), status: "new", created_at: app.util.dbDate() });
        } catch (any e) {
            cflog(file = "dotcfpress", type = "error", text = "Lead webhook: the lead could not be kept: #e.message#");
        }
    }

}
