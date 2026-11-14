<cfinclude template="_boot.cfm">
<cfscript>
// Signing out only by POST (with the CSRF token), so a link elsewhere can't sign anyone out.
if (cgi.request_method == "POST") {
    structDelete(session, "dpUser");
    structDelete(session, "dpCsrf");
    try { sessionInvalidate(); } catch (any ignored) {}
}
location("login.cfm", false, 303);
</cfscript>
