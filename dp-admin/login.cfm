<cfinclude template="_boot.cfm">
<cfscript>
if (app.users.count() == 0) location("setup.cfm", false);
message = "";
nextPage = form.next ?: (url.next ?: "index.cfm");
// Only pages of the administration: never another site.
if (!reFind("^[a-z0-9-]+\.cfm(\?[^\r\n]*)?$", nextPage)) nextPage = "index.cfm";
if (structKeyExists(session, "dpUser")) location(nextPage, false);
// Step two (two-step sign-in): the password was right a moment ago; the code is still to come.
pending = session.dpPending ?: {};
if (!isStruct(pending) || !structKeyExists(pending, "id") || dateDiff("n", pending.at, now()) > 5) { structDelete(session, "dpPending"); pending = {}; }
if (structKeyExists(url, "restart")) { structDelete(session, "dpPending"); pending = {}; }

signIn = function(user) {
    sessionRotate();
    session.dpUser = user;
    session.dpCsrf = app.util.randomToken(16);
};

if (cgi.request_method == "POST") {
    if (structKeyExists(form, "code") && !structIsEmpty(pending)) {
        result = app.users.verifyCode(pending.id, form.code);
        if (result.ok) {
            structDelete(session, "dpPending");
            signIn(result.user);
            if (structKeyExists(result, "recoveryLeft"))
                ui.flash("You signed in with a recovery code; #result.recoveryLeft# left. Make new ones in Your profile if you are running low.", result.recoveryLeft < 3 ? "bad" : "good");
            location(nextPage, false, 303);
        }
        message = result.message;
    } else {
        result = app.users.authenticate(form.username ?: "", form.password ?: "");
        if (result.ok && result.needsCode) {
            session.dpPending = { id: result.userId, at: now() };
            pending = session.dpPending;
        } else if (result.ok) {
            signIn(result.user);
            location(nextPage, false, 303);
        } else {
            message = result.message;
        }
    }
}
</cfscript>
<cfoutput><!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><meta name="robots" content="noindex">
<title>Sign in · #ui.e(app.options.get("site.title"))#</title><link rel="icon" href="#app.asset('dp-admin/assets/favicon.svg')#" type="image/svg+xml"><link rel="stylesheet" href="#app.asset('dp-admin/assets/admin.css')#"></head>
<body class="center-page">
<script>try { localStorage.removeItem('dp-editor'); } catch (e) {}</script>
<main class="center-card">
  <p class="logo"><span class="logo-mark" aria-hidden="true"></span> #ui.e(app.options.get("site.title"))#</p>
  <cfif structIsEmpty(pending)>
    <h1>Sign in</h1>
    #ui.takeFlash()#
    <cfif len(message)>#ui.notice(ui.e(message), "bad")#</cfif>
    <form method="post" class="stack">
      #ui.csrfField()#
      <input type="hidden" name="next" value="#ui.attr(nextPage)#">
      #ui.field("User name", ui.input("username", form.username ?: "", { required: true, autocomplete: "username", autofocus: true, autocapitalize: "none", spellcheck: "false" }), "Or your email, if your profile has one.", "f-username")#
      #ui.field("Password", ui.input("password", "", { type: "password", required: true, autocomplete: "current-password" }), "", "f-password")#
      <button class="btn primary" type="submit">Sign in</button>
    </form>
  <cfelse>
    <h1>Two-step sign-in</h1>
    <cfif len(message)>#ui.notice(ui.e(message), "bad")#</cfif>
    <form method="post" class="stack">
      #ui.csrfField()#
      <input type="hidden" name="next" value="#ui.attr(nextPage)#">
      #ui.field("Code", ui.input("code", "", { required: true, autocomplete: "one-time-code", inputmode: "numeric", autofocus: true, maxlength: 11, class: "code-input" }), "The 6 digits your authenticator app shows for this site, or one of your recovery codes.", "f-code")#
      <button class="btn primary" type="submit">Continue</button>
    </form>
    <p class="muted small"><a href="login.cfm?restart=1">Use a different account</a></p>
  </cfif>
  <p class="muted small"><a href="#ui.attr(app.siteUrl())#/">← Back to the site</a></p>
</main>
</body></html>
</cfoutput>
