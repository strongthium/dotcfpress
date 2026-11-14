/**
 * Mail goes out through the site's DotCF mail settings (Servers, the server, Mail): DotCFPress names no mail
 * server. The sender is Settings, Mail, else no-reply@ the site's domain.
 */
component {

    public any function init(required any app) {
        variables.app = arguments.app;
        return this;
    }

    /** Sends an HTML mail with a plain-text part. Returns "" or why it could not be sent. */
    public string function send(required string to, required string subject, required string html, string replyTo = "") {
        var o = variables.app.options;
        var from = trim(o.get("mail.from", ""));
        if (!len(from)) from = "no-reply@" & reReplace(reReplace(variables.app.siteUrl(), "^https?://(www\.)?", ""), "[:/].*$", "");
        var name = trim(o.get("mail.fromName", o.get("site.title", "")));
        if (len(from) && len(name)) from = """" & replace(name, """", "", "all") & """ <" & from & ">";
        var text = variables.app.util.stripHtml(arguments.html);
        try {
            var attrs = { to: arguments.to, from: from, subject: arguments.subject, type: "html", charset: "utf-8" };
            if (len(arguments.replyTo) && isValid("email", arguments.replyTo)) attrs.replyTo = arguments.replyTo;
            cfmail(attributeCollection = attrs) {
                cfmailpart(type = "text/plain", charset = "utf-8") { writeOutput(text); }
                cfmailpart(type = "text/html", charset = "utf-8") { writeOutput(arguments.html); }
            }
            return "";
        } catch (any e) {
            cflog(file = "dotcfpress", type = "error", text = "Mail to #arguments.to# failed: #e.message#");
            return e.message;
        }
    }

    /** A plain, readable HTML mail: a heading and rows of label and value. */
    public string function table(required string heading, required array rows, string footer = "") {
        var util = variables.app.util;
        var html = '<div style="font:15px/1.5 -apple-system,Segoe UI,Roboto,sans-serif;color:##1d1d1f;max-width:640px">'
            & '<h2 style="font-size:18px;margin:0 0 16px">#util.e(arguments.heading)#</h2><table style="border-collapse:collapse;width:100%">';
        for (var r in arguments.rows) {
            html &= '<tr><th style="text-align:left;vertical-align:top;padding:8px 12px 8px 0;border-top:1px solid ##e5e5e5;width:30%;font-weight:600">#util.e(r.label)#</th>'
                & '<td style="padding:8px 0;border-top:1px solid ##e5e5e5;white-space:pre-wrap">#util.e(r.value)#</td></tr>';
        }
        html &= '</table>';
        if (len(arguments.footer)) html &= '<p style="color:##6e6e73;font-size:13px;margin-top:20px">#util.e(arguments.footer)#</p>';
        return html & '</div>';
    }

}
