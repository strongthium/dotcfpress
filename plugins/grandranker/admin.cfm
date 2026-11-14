<!--- The importer's page in Plugins: import now, and what the last import did. Sees app, ui, me and plugin. --->
<cfscript>
if (cgi.request_method == "POST" && (form.action ?: "") == "grandranker-run") {
    ui.requireCsrf(form._csrf ?: "");
    plugin.run("manual");
}
log = app.options.get("grandranker.log", {});
</cfscript>
<cfoutput>
<h2>Import</h2>
<p class="muted">The feed is read #((app.plugins.setting("grandranker", "frequency") ?: "hourly") == "daily" ? "once a day" : ((app.plugins.setting("grandranker", "frequency") ?: "") == "twicedaily" ? "twice a day" : "every hour"))#, when the site has visitors.
  <cfif len(app.options.get("grandranker.lastRun", ""))>Last read #ui.when(app.options.get("grandranker.lastRun"))#.</cfif></p>
<form method="post">#ui.csrfField()#<input type="hidden" name="slug" value="grandranker"><button class="btn" name="action" value="grandranker-run">Import now</button></form>
<cfif isStruct(log) and structKeyExists(log, "rows")>
  <cfif len(log.error ?: "")>#ui.notice(ui.e(log.error), "bad")#</cfif>
  <cfif arrayLen(log.rows)>
  <table class="table">
    <thead><tr><th>Article</th><th>What happened</th></tr></thead>
    <tbody>
    <cfloop array="#log.rows#" item="r">
      <tr><td data-label="Article"><cfif val(r.postId)><a href="edit.cfm?id=#val(r.postId)#">#ui.e(r.title)#</a><cfelse>#ui.e(r.title)#</cfif></td>
        <td data-label="What happened"><span class="badge badge-#r.status eq 'failed' ? 'trash' : (r.status eq 'skipped' ? 'draft' : 'published')#">#ui.e(r.status)#</span> #ui.e(r.message)#</td></tr>
    </cfloop>
    </tbody>
  </table>
  </cfif>
</cfif>
</cfoutput>
