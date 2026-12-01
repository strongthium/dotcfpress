<!--- The importer's page in Plugins: import now, what the last import did, and the articles brought in (to remove one
      for good, so the next import brings it in again). Sees app, ui, me and plugin. --->
<cfscript>
done = "";
failed = "";
if (cgi.request_method == "POST") {
    act = form.action ?: "";
    if (listFind("grandranker-run,grandranker-purge,grandranker-purge-trash", act)) ui.requireCsrf(form._csrf ?: "");
    if (act == "grandranker-run") plugin.run("manual");
    if (act == "grandranker-purge" || act == "grandranker-purge-trash") {
        ids = [];
        if (act == "grandranker-purge") arrayAppend(ids, val(form.id ?: 0));
        else for (p in plugin.importedPosts()) if (p.status == "trash") arrayAppend(ids, p.id);
        posts = 0; pictures = 0;
        for (id in ids) {
            if (id <= 0) continue;
            try { pictures += plugin.purge(id); posts++; } catch (any e) { failed = e.message; }
        }
        if (posts) done = (posts == 1 ? "Removed for good" : "#posts# articles removed for good")
            & (pictures ? ", with #pictures# picture#pictures == 1 ? '' : 's'#" : "") & ". The next import brings #posts == 1 ? 'it' : 'them'# in again.";
    }
}
log = app.options.get("grandranker.log", {});
imported = plugin.importedPosts();
trashed = arrayLen(arrayFilter(imported, function(p) { return p.status == "trash"; }));
</cfscript>
<cfoutput>
<h2>Import</h2>
<cfif len(done)>#ui.notice(ui.e(done))#</cfif>
<cfif len(failed)>#ui.notice(ui.e(failed), "bad")#</cfif>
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
      <tr><td data-label="Article"><cfif val(r.postId) and !isNull(app.content.getPost(val(r.postId)))><a href="edit.cfm?id=#val(r.postId)#">#ui.e(r.title)#</a><cfelse>#ui.e(r.title)#</cfif></td>
        <td data-label="What happened"><span class="badge badge-#r.status eq 'failed' ? 'trash' : (r.status eq 'skipped' ? 'draft' : 'published')#">#ui.e(r.status)#</span> #ui.e(r.message)#</td></tr>
    </cfloop>
    </tbody>
  </table>
  </cfif>
</cfif>

<h2>Articles brought in</h2>
<p class="muted">An article in the trash isn't imported again. <strong>Remove for good</strong> deletes the post and the pictures the import copied for it,
  so the next import brings the article in again, fresh from the feed.</p>
<cfif trashed>
<form method="post">#ui.csrfField()#<input type="hidden" name="slug" value="grandranker">
  <button class="btn danger" name="action" value="grandranker-purge-trash" data-confirm="Remove the #trashed# imported article#trashed == 1 ? '' : 's'# in the trash for good? The next import brings #trashed == 1 ? 'it' : 'them'# in again.">Remove the #trashed# in the trash for good</button>
</form>
</cfif>
<cfif arrayLen(imported)>
<table class="table">
  <thead><tr><th>Article</th><th>Status</th><th>Date</th><th><span class="visually-hidden">Actions</span></th></tr></thead>
  <tbody>
  <cfloop array="#imported#" item="p">
    <tr>
      <td data-label="Article"><a href="edit.cfm?id=#p.id#">#ui.e(len(p.title) ? p.title : "(no title)")#</a></td>
      <td data-label="Status">#ui.statusBadge(p)#</td>
      <td data-label="Date" class="nowrap">#ui.when(len(p.published_at) ? p.published_at : p.updated_at)#</td>
      <td class="actions">
        <form method="post">#ui.csrfField()#<input type="hidden" name="slug" value="grandranker"><input type="hidden" name="id" value="#p.id#">
          <button class="btn small ghost danger" name="action" value="grandranker-purge" data-confirm="Remove “#ui.attr(p.title)#” for good? The next import brings it in again.">Remove for good</button>
        </form>
      </td>
    </tr>
  </cfloop>
  </tbody>
</table>
<cfelse>
  <p class="muted">Nothing brought in yet.</p>
</cfif>
</cfoutput>
