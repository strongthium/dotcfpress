<cfinclude template="_boot.cfm">
<cfscript>
ui.require("themes");
pageTitle = "Appearance";
nav = "appearance";
active = app.themes.active();
if (cgi.request_method == "POST") {
    if ((form.action ?: "") == "activate") {
        app.themes.activate(form.theme ?: "");
        ui.redirect("appearance.cfm", "Theme switched.");
    }
    if ((form.action ?: "") == "settings") {
        values = {};
        for (s in app.themes.info(active).settings) {
            v = form["s_" & s.id] ?: "";
            if ((s.type ?: "text") == "bool") v = v == "true" || listFind(v, "true") > 0;
            if ((s.type ?: "text") == "color" && len(v) && !reFind("^##[0-9a-fA-F]{3,8}$", v)) v = s.default ?: "";
            values[s.id] = v;
        }
        app.themes.saveSettings(active, values);
        ui.redirect("appearance.cfm", "Saved.");
    }
}
themes = app.themes.list();
current = app.themes.info(active);
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<section class="theme-grid">
  <cfloop array="#themes#" item="t">
    <article class="panel theme-card<cfif t.slug eq active> is-active</cfif>">
      <cfif len(t.screenshot)><img src="#ui.attr(t.screenshot)#" alt=""><cfelse><div class="theme-placeholder" aria-hidden="true">#ui.e(left(t.name, 1))#</div></cfif>
      <h2>#ui.e(t.name)# <span class="muted small">#ui.e(t.version)#</span></h2>
      <p class="muted">#ui.e(t.description)#</p>
      <cfif t.slug eq active>
        <span class="badge badge-published">Active</span>
      <cfelse>
        <form method="post">#ui.csrfField()#<input type="hidden" name="theme" value="#ui.attr(t.slug)#"><button class="btn small" name="action" value="activate">Activate</button></form>
      </cfif>
    </article>
  </cfloop>
</section>
<cfif arrayLen(current.settings)>
  <section class="panel">
    <h2>Customize #ui.e(current.name)#</h2>
    <form method="post" class="stack">
      #ui.csrfField()#
      <cfset lastGroup = "">
      <cfloop array="#current.settings#" item="s">
        <cfif len(s.group ?: "") and (s.group ?: "") neq lastGroup><cfset lastGroup = s.group><h3 class="settings-group">#ui.e(s.group)#</h3></cfif>
        #ui.field(s.label, ui.settingControl(s, app.themes.setting(s.id, active), "s_"), ui.e(s.help ?: ""), "f-s_" & s.id)#
      </cfloop>
      <button class="btn primary" name="action" value="settings">Save</button>
    </form>
  </section>
</cfif>
<p class="muted small">Themes are folders in <code>themes/</code>. To bring a WordPress theme over, see <code>instructions.md</code>.</p>
</cfoutput>
<cfinclude template="_footer.cfm">
