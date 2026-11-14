<cfinclude template="_boot.cfm">
<cfscript>
ui.require("users");
pageTitle = "Users";
nav = "users";
if (cgi.request_method == "POST" && (form.action ?: "") == "delete") {
    uid = val(form.id);
    if (uid == me.id) ui.redirect("users.cfm", "You can't delete yourself.", "bad");
    app.users.delete(uid, me.id);
    ui.redirect("users.cfm", "Deleted. Their posts are now yours.");
}
people = app.users.list();
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<div class="toolbar"><span></span><a class="btn primary" href="user-edit.cfm">Add a user</a></div>
<table class="table">
  <thead><tr><th>Name</th><th>User name</th><th>Email</th><th>Role</th><th>Last sign-in</th><th><span class="visually-hidden">Actions</span></th></tr></thead>
  <tbody>
  <cfloop array="#people#" item="u">
    <tr>
      <td data-label="Name"><a class="strong" href="user-edit.cfm?id=#u.id#">#ui.e(u.name)#</a></td>
      <td data-label="User name">#ui.e(u.username)#<cfif val(u.totp_enabled)> <span class="badge" title="Two-step sign-in on">2FA</span></cfif></td>
      <td data-label="Email">#ui.e(u.email)#</td>
      <td data-label="Role">#ui.e(u.role)#</td>
      <td data-label="Last sign-in">#ui.when(u.last_login)#</td>
      <td class="actions"><cfif u.id neq me.id><form method="post">#ui.csrfField()#<input type="hidden" name="id" value="#u.id#"><button class="btn small ghost danger" name="action" value="delete" data-confirm="Delete #ui.attr(u.name)#? Their posts become yours.">Delete</button></form></cfif></td>
    </tr>
  </cfloop>
  </tbody>
</table>
<p class="muted small">Admins can do everything; editors everything but settings, users, themes and plugins; authors write their own posts and upload media.</p>
</cfoutput>
<cfinclude template="_footer.cfm">
