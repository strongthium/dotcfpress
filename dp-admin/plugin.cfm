<cfinclude template="_boot.cfm">
<cfscript>
ui.require("plugins");
nav = "plugins";
slug = url.slug ?: (form.slug ?: "");
info = app.plugins.info(slug);
if (structIsEmpty(info) || !app.plugins.isActive(slug)) ui.redirect("plugins.cfm", "That plugin is not switched on.", "bad");
pageTitle = info.name;
if (cgi.request_method == "POST" && (form.action ?: "") == "settings") {
    values = {};
    for (s in info.settings) {
        v = form["s_" & s.id] ?: "";
        if ((s.type ?: "text") == "bool") v = v == "true" || listFind(v, "true") > 0;
        values[s.id] = v;
    }
    app.plugins.saveSettings(slug, values);
    ui.redirect("plugin.cfm?slug=" & encodeForURL(slug), "Saved.");
}
plugin = app.plugins.instance(slug);
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<cfif arrayLen(info.settings)>
  <section class="panel">
    <h2>Settings</h2>
    <form method="post" class="stack">
      #ui.csrfField()#
      <input type="hidden" name="slug" value="#ui.attr(slug)#">
      <cfloop array="#info.settings#" item="s">
        #ui.field(s.label, ui.settingControl(s, app.plugins.setting(slug, s.id), "s_"), ui.e(s.help ?: ""), "f-s_" & s.id)#
      </cfloop>
      <button class="btn primary" name="action" value="settings">Save</button>
    </form>
  </section>
</cfif>
<cfif len(info.admin.file ?: "") and reFind("^[a-z0-9_-]+\.cfm$", info.admin.file)>
  <!--- The plugin's own page: it sees app, ui, me and plugin. --->
  <section class="panel">
    <cfinclude template="/plugins/#slug#/#info.admin.file#">
  </section>
</cfif>
</cfoutput>
<cfinclude template="_footer.cfm">
