<cfinclude template="_boot.cfm">
<cfscript>
uid = val(url.id ?: (form.id ?: 0));
self = uid == me.id;
if (!self) ui.require("users");
nav = self ? "dashboard" : "users";
errors = [];
newCodes = [];
setupSecret = "";
action = form.action ?: "save";
if (cgi.request_method == "POST") {
    try {
        switch (action) {
            // Two-step sign-in, for the person themself.
            case "totp-start":
                if (!self) throw(type = "DotCFPress.Invalid", message = "Each person sets up two-step sign-in for themself");
                session.dpTotpSetup = app.users.newTotpSecret();
                break;
            case "totp-confirm":
                if (!self || !len(session.dpTotpSetup ?: "")) throw(type = "DotCFPress.Invalid", message = "Start the set-up again");
                newCodes = app.users.enableTotp(me.id, session.dpTotpSetup, form.code ?: "");
                structDelete(session, "dpTotpSetup");
                break;
            case "totp-cancel":
                structDelete(session, "dpTotpSetup");
                break;
            case "totp-codes":
                if (!self) throw(type = "DotCFPress.Invalid", message = "Only for your own account");
                if (!app.users.checkPassword(me.id, form.currentPassword ?: "")) throw(type = "DotCFPress.Invalid", message = "That password isn't right");
                newCodes = app.users.renewRecoveryCodes(me.id);
                break;
            case "totp-off":
                // Yourself: with your password. An admin, for someone who lost their phone: without.
                if (self && !app.users.checkPassword(me.id, form.currentPassword ?: "")) throw(type = "DotCFPress.Invalid", message = "That password isn't right");
                app.users.disableTotp(uid);
                ui.redirect("user-edit.cfm?id=#uid#", "Two-step sign-in is off.");
                break;
            default:
                input = { id: uid, username: form.username ?: "", name: form.name ?: "", email: form.email ?: "", bio: form.bio ?: "", password: form.password ?: "" };
                if (!self) input.role = form.role ?: "author";
                if (len(input.password) && input.password != (form.password2 ?: "")) throw(type = "DotCFPress.Invalid", message = "The two passwords are different");
                savedId = app.users.save(input);
                ui.redirect(self || !ui.can("users") ? "user-edit.cfm?id=#savedId#" : "users.cfm", "Saved.");
        }
    } catch (any e) {
        arrayAppend(errors, e.message);
    }
}
person = uid ? app.users.get(uid) : javacast("null", "");
if (isNull(variables.person)) person = { id: 0, username: form.username ?: "", name: form.name ?: "", email: form.email ?: "", role: form.role ?: "author", bio: form.bio ?: "", totp_enabled: 0 };
setupSecret = self && val(person.totp_enabled) == 0 ? (session.dpTotpSetup ?: "") : "";
pageTitle = self ? "Your profile" : (person.id ? person.name : "Add a user");
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<cfloop array="#errors#" item="err">#ui.notice(ui.e(err), "bad")#</cfloop>
<form method="post" class="panel stack narrow-form">
  #ui.csrfField()#
  <input type="hidden" name="id" value="#person.id#">
  <div class="grid-2">
    #ui.field("User name", ui.input("username", person.username, { required: true, autocomplete: "username", autocapitalize: "none", spellcheck: "false", pattern: "[A-Za-z0-9][A-Za-z0-9._\-]{2,59}" }), "For signing in.", "f-username")#
    #ui.field("Name", ui.input("name", person.name, { autocomplete: "name" }), "Shown on posts. Empty: the user name.", "f-name")#
  </div>
  #ui.field("Email (optional)", ui.input("email", person.email, { type: "email", autocomplete: "email" }), "Where mail for this person goes (test mail, notices); it also works in place of the user name when signing in.", "f-email")#
  <cfif not self>#ui.field("Role", ui.select("role", [{ value: "author", label: "Author" }, { value: "editor", label: "Editor" }, { value: "admin", label: "Admin" }], person.role), "", "f-role")#</cfif>
  #ui.field("About", ui.textarea("bio", person.bio, { rows: 3 }), "Shown under their posts and on their author page.", "f-bio")#
  <h2>#person.id ? "Change the password" : "Password"#</h2>
  <div class="grid-2">
    #ui.field("Password", ui.input("password", "", { type: "password", autocomplete: "new-password", minlength: 10 }), person.id ? "Empty: unchanged." : "At least 10 characters.", "f-password")#
    #ui.field("Again", ui.input("password2", "", { type: "password", autocomplete: "new-password" }), "", "f-password2")#
  </div>
  <button class="btn primary" type="submit">Save</button>
</form>

<cfif person.id>
<section class="panel stack narrow-form" id="two-step">
  <h2>Two-step sign-in</h2>
  <cfif arrayLen(newCodes)>
    #ui.notice("Two-step sign-in is on. Keep these recovery codes somewhere safe (a password manager, or on paper): each lets you in once if you lose your phone. They are shown only now.", "good")#
    <ol class="recovery-codes"><cfloop array="#newCodes#" item="c"><li><code>#c#</code></li></cfloop></ol>
    <p><button class="btn small" type="button" data-copy="#ui.attr(arrayToList(newCodes, chr(10)))#">Copy the codes</button></p>
  </cfif>
  <cfif val(person.totp_enabled) eq 1>
    <p><span class="badge badge-published">On</span> Signing in asks for a code from an authenticator app after the password.
      <cfif self>#app.users.recoveryCodesLeft(me.id)# recovery codes left.</cfif></p>
    <cfif self>
      <form method="post" class="stack">
        #ui.csrfField()#
        <input type="hidden" name="id" value="#person.id#">
        #ui.field("Your password", ui.input("currentPassword", "", { type: "password", autocomplete: "current-password", required: true }), "To make new recovery codes or turn two-step sign-in off.", "f-currentPassword")#
        <div class="row">
          <button class="btn" type="submit" name="action" value="totp-codes">New recovery codes</button>
          <button class="btn ghost danger" type="submit" name="action" value="totp-off">Turn off</button>
        </div>
      </form>
    <cfelse>
      <form method="post">
        #ui.csrfField()#
        <input type="hidden" name="id" value="#person.id#">
        <button class="btn ghost danger" type="submit" name="action" value="totp-off" data-confirm="Turn off two-step sign-in for #ui.attr(person.name)#? They sign in with only their password until they set it up again.">Turn off (lost phone)</button>
      </form>
    </cfif>
  <cfelseif not self>
    <p class="muted">Off. Each person turns it on in their own profile.</p>
  <cfelseif len(setupSecret)>
    <cfset otpUri = app.users.totpUri(setupSecret, person)>
    <ol class="steps">
      <li>Open an authenticator app on your phone (Google Authenticator, Microsoft Authenticator, 1Password, Authy…) and add an account by scanning this code.</li>
    </ol>
    <div class="totp-setup">
      <div class="qr" data-qr="#ui.attr(otpUri)#" role="img" aria-label="QR code for your authenticator app"></div>
      <div class="stack">
        <p class="small muted">Can't scan it? Type this key into the app (time-based):</p>
        <p><code class="totp-key">#reReplace(setupSecret, "(.{4})", "\1 ", "all")#</code></p>
        <p class="small"><a href="#ui.attr(otpUri)#">Open in an authenticator app on this device</a></p>
      </div>
    </div>
    <form method="post" class="stack">
      #ui.csrfField()#
      <input type="hidden" name="id" value="#person.id#">
      #ui.field("Code from the app", ui.input("code", "", { required: true, autocomplete: "one-time-code", inputmode: "numeric", maxlength: 7, class: "code-input" }), "Type the 6 digits it shows now, to make sure it is set up.", "f-code")#
      <div class="row">
        <button class="btn primary" type="submit" name="action" value="totp-confirm">Turn on</button>
        <button class="btn ghost" type="submit" name="action" value="totp-cancel" formnovalidate>Cancel</button>
      </div>
    </form>
    <script src="#app.asset('dp-admin/assets/qr.js')#" defer></script>
  <cfelse>
    <p class="muted">Off. With it on, signing in also asks for a 6-digit code from an app on your phone, so a stolen password isn't enough.</p>
    <form method="post">
      #ui.csrfField()#
      <input type="hidden" name="id" value="#person.id#">
      <button class="btn" type="submit" name="action" value="totp-start">Set up two-step sign-in</button>
    </form>
  </cfif>
</section>
</cfif>
</cfoutput>
<cfinclude template="_footer.cfm">
