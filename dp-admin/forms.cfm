<cfinclude template="_boot.cfm">
<cfscript>
ui.require("forms");
pageTitle = "Forms";
nav = "forms";
if (cgi.request_method == "POST" && (form.action ?: "") == "delete") {
    app.forms.delete(val(form.id));
    ui.redirect("forms.cfm", "Deleted the form and its entries.");
}
list = app.forms.list();
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<div class="toolbar"><p class="muted">Place a form on any page with its shortcode. Entries are kept here and mailed through the site's DotCF mail settings.</p><a class="btn primary" href="form-edit.cfm">New form</a></div>
<cfif arrayLen(list)>
<table class="table">
  <thead><tr><th>Form</th><th>Shortcode</th><th>Fields</th><th>Entries</th><th><span class="visually-hidden">Actions</span></th></tr></thead>
  <tbody>
  <cfloop array="#list#" item="f">
    <tr>
      <td data-label="Form"><a class="strong" href="form-edit.cfm?id=#f.id#">#ui.e(f.title)#</a></td>
      <td data-label="Shortcode"><code>[form slug="#ui.e(f.slug)#"]</code></td>
      <td data-label="Fields">#arrayLen(f.fields)#</td>
      <td data-label="Entries"><a href="entries.cfm?form=#f.id#">#f.entry_count#</a></td>
      <td class="actions"><form method="post">#ui.csrfField()#<input type="hidden" name="id" value="#f.id#"><button class="btn small ghost danger" name="action" value="delete" data-confirm="Delete #ui.attr(f.title)# and its #f.entry_count# entries?">Delete</button></form></td>
    </tr>
  </cfloop>
  </tbody>
</table>
<cfelse>
  <div class="empty-state"><p>No forms yet.</p><a class="btn primary" href="form-edit.cfm">Design one</a></div>
</cfif>
</cfoutput>
<cfinclude template="_footer.cfm">
