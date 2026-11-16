<cfscript>
// Included first by every page of the administration: who is signed in, the CSRF check, no caching or indexing.
app = application.dp;
ui = new core.AdminUi(app);
pageName = lCase(listFirst(listLast(cgi.script_name, "/"), "."));
cfheader(name = "Cache-Control", value = "no-store");
cfheader(name = "X-Robots-Tag", value = "noindex, nofollow");

if (!app.isReady() && pageName != "setup") location("setup.cfm", false);
if (cgi.request_method == "POST") ui.requireCsrf(form._csrf ?: (getHttpRequestData().headers["X-DP-CSRF"] ?: ""));

me = javacast("null", "");
if (!listFind("login,setup", pageName)) {
    if (!structKeyExists(session, "dpUser")) {
        location("login.cfm?next=" & encodeForURL(listLast(cgi.script_name, "/") & (len(cgi.query_string) ? "?" & cgi.query_string : "")), false);
    }
    me = app.users.get(session.dpUser.id);
    if (isNull(variables.me)) {
        structDelete(session, "dpUser");
        location("login.cfm", false);
    }
    session.dpUser = me;
}
</cfscript>
