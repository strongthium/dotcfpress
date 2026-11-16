<cfinclude template="_boot.cfm">
<cfscript>
ui.require("forms");
nav = "forms";
f = app.forms.get(val(url.form ?: 0));
if (isNull(variables.f)) ui.redirect("forms.cfm", "No such form.", "bad");
if ((url.export ?: "") == "csv") {
    cfheader(name = "Content-Disposition", value = "attachment; filename=""#f.slug#-entries.csv""");
    cfcontent(type = "text/csv; charset=utf-8", reset = true);
    writeOutput(app.forms.csv(f.id));
    abort;
}
if (cgi.request_method == "POST" && (form.action ?: "") == "delete") {
    app.forms.deleteEntry(val(form.id));
    ui.redirect("entries.cfm?form=#f.id#", "Entry deleted.");
}
pageTitle = "Entries: " & f.title;
result = app.forms.entries(f.id, val(url.page ?: 1));
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<div class="toolbar"><a class="btn ghost" href="form-edit.cfm?id=#f.id#">Edit the form</a><a class="btn" href="entries.cfm?form=#f.id#&export=csv">Download CSV</a></div>
<cfif arrayLen(result.items)>
  <div class="entries">
  <cfloop array="#result.items#" item="en">
    <article class="panel entry-card">
      <header class="panel-head"><strong>#ui.when(en.created_at)#</strong><span class="muted small">#ui.e(en.ip)# · #ui.e(en.page)#</span>
        <form method="post">#ui.csrfField()#<input type="hidden" name="id" value="#en.id#"><button class="btn small ghost danger" name="action" value="delete" data-confirm="Delete this entry?">Delete</button></form></header>
      <dl>
        <cfloop array="#f.fields#" item="fld">
          <cfif fld.type neq "hidden" or len(en.data[fld.name] ?: "")>
            <dt>#ui.e(fld.label)#</dt><dd>#ui.e(isArray(en.data[fld.name] ?: "") ? arrayToList(en.data[fld.name], ", ") : (en.data[fld.name] ?: ""))#</dd>
          </cfif>
        </cfloop>
      </dl>
    </article>
  </cfloop>
  </div>
  #ui.pager(val(url.page ?: 1), result.pages, "entries.cfm?form=#f.id#")#
<cfelse>
  <div class="empty-state"><p>No entries yet. Place <code>[form slug="#ui.e(f.slug)#"]</code> on a page.</p></div>
</cfif>
</cfoutput>
<cfinclude template="_footer.cfm">
