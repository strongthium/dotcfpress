<cfinclude template="_boot.cfm">
<cfscript>
ui.require("plugins");
pageTitle = "Plugins";
nav = "plugins";
if (cgi.request_method == "POST") {
    try {
        if ((form.action ?: "") == "activate") { app.plugins.activate(form.slug); ui.redirect("plugins.cfm", "Plugin switched on."); }
        if ((form.action ?: "") == "deactivate") { app.plugins.deactivate(form.slug); ui.redirect("plugins.cfm", "Plugin switched off."); }
    } catch (any e) {
        ui.redirect("plugins.cfm", "The plugin could not start: " & ui.e(e.message), "bad");
    }
}
plugins = app.plugins.list();
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<cfif arrayLen(plugins)>
<table class="table">
  <thead><tr><th>Plugin</th><th>Description</th><th><span class="visually-hidden">Actions</span></th></tr></thead>
  <tbody>
  <cfloop array="#plugins#" item="p">
    <tr>
      <td data-label="Plugin"><strong>#ui.e(p.name)#</strong><div class="muted small">#ui.e(p.version)#<cfif len(p.author)> · #ui.e(p.author)#</cfif></div>
        <cfif len(p.error)><div class="err">#ui.e(p.error)#</div></cfif></td>
      <td data-label="Description">#ui.e(p.description)#</td>
      <td class="actions">
        <form method="post">#ui.csrfField()#<input type="hidden" name="slug" value="#ui.attr(p.slug)#">
          <cfif p.active>
            <cfif arrayLen(p.settings) or not structIsEmpty(p.admin)><a class="btn small ghost" href="plugin.cfm?slug=#encodeForURL(p.slug)#">Settings</a></cfif>
            <button class="btn small ghost" name="action" value="deactivate">Switch off</button>
          <cfelse>
            <button class="btn small" name="action" value="activate">Switch on</button>
          </cfif>
        </form>
      </td>
    </tr>
  </cfloop>
  </tbody>
</table>
<cfelse>
  <div class="empty-state"><p>No plugins in <code>plugins/</code>.</p></div>
</cfif>
<p class="muted small">Plugins are folders in <code>plugins/</code> with a plugin.json and a Plugin.cfc. To bring a WordPress plugin over, see <code>instructions.md</code>.</p>
</cfoutput>
<cfinclude template="_footer.cfm">
