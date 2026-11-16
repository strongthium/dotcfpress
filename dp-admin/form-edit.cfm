<cfinclude template="_boot.cfm">
<cfscript>
ui.require("forms");
nav = "forms";
id = val(url.id ?: (form.id ?: 0));
errors = [];
if (cgi.request_method == "POST") {
    try {
        settings = {
            submitLabel: form.submitLabel ?: "Send", successMessage: form.successMessage ?: "", redirect: trim(form.redirect ?: ""),
            notify: trim(form.notify ?: ""), subject: form.subject ?: "", store: (form.store ?: "false") == "true",
            honeypot: (form.honeypot ?: "false") == "true", minSeconds: val(form.minSeconds ?: 3),
            confirmEmail: (form.confirmEmail ?: "false") == "true", confirmSubject: form.confirmSubject ?: "", confirmMessage: form.confirmMessage ?: ""
        };
        for (address in app.util.splitList(settings.notify)) if (!isValid("email", address)) throw(type = "DotCFPress.Invalid", message = "#address# is not an email address");
        savedId = app.forms.save({ id: id, title: form.title ?: "", slug: form.slug ?: "", fields: form.fields ?: "[]", settings: serializeJSON(settings) });
        ui.redirect("form-edit.cfm?id=#savedId#", "Saved.");
    } catch (any e) {
        arrayAppend(errors, e.message);
    }
}
f = id ? app.forms.get(id) : javacast("null", "");
if (isNull(variables.f)) f = { id: 0, title: form.title ?: "", slug: form.slug ?: "", fields: app.util.fromJson(form.fields ?: "[]", []), settings: app.forms.defaultSettings() };
pageTitle = f.id ? "Form: " & f.title : "New form";
s = f.settings;
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<cfloop array="#errors#" item="err">#ui.notice(ui.e(err), "bad")#</cfloop>
<form method="post" data-form-builder>
  #ui.csrfField()#
  <input type="hidden" name="id" value="#f.id#">
  <input type="hidden" name="fields" value="#ui.attr(serializeJSON(f.fields))#" data-fields-json>
  <div class="editor-layout">
    <div class="editor-main">
      <section class="panel">
        <div class="grid-2">
          #ui.field("Title", ui.input("title", f.title, { required: true }), "", "f-title")#
          #ui.field("Shortcode name", ui.input("slug", f.slug, { placeholder: "made from the title" }), f.id ? "Use <code>[form slug=""" & ui.e(f.slug) & """]</code>" : "", "f-slug")#
        </div>
      </section>
      <section class="panel">
        <div class="panel-head"><h2>Fields</h2><span class="muted small">Drag-free: use the arrows to reorder.</span></div>
        <div class="fb-list" data-fb-list></div>
        <div class="row wrap">
          <select data-fb-type aria-label="Field type">
            <cfloop array="#app.forms.fieldTypes()#" item="ft"><option value="#ft#">#ft#</option></cfloop>
          </select>
          <button class="btn small" type="button" data-fb-add>Add field</button>
        </div>
      </section>
    </div>
    <aside class="editor-side">
      <section class="panel">
        <h2>After sending</h2>
        #ui.field("Button label", ui.input("submitLabel", s.submitLabel), "", "f-submitLabel")#
        #ui.field("Thank-you message", ui.textarea("successMessage", s.successMessage, { rows: 2 }), "", "f-successMessage")#
        #ui.field("Or go to", ui.input("redirect", s.redirect, { placeholder: "/thank-you/" }), "", "f-redirect")#
      </section>
      <section class="panel">
        <h2>Notifications</h2>
        #ui.field("Send entries to", ui.input("notify", s.notify, { placeholder: "you@example.com, team@example.com" }), "Through the site's mail settings in DotCF. The sender's email field becomes Reply-To.", "f-notify")#
        #ui.field("Subject", ui.input("subject", s.subject), "{form} and {site} are filled in.", "f-subject")#
        #ui.toggle("confirmEmail", s.confirmEmail, "Send the sender a copy")#
        #ui.field("Copy subject", ui.input("confirmSubject", s.confirmSubject), "", "f-confirmSubject")#
        #ui.field("Copy message", ui.textarea("confirmMessage", s.confirmMessage, { rows: 2 }), "", "f-confirmMessage")#
      </section>
      <section class="panel">
        <h2>Entries and spam</h2>
        #ui.toggle("store", s.store, "Keep entries here")#
        #ui.toggle("honeypot", s.honeypot, "Hidden field robots fill in")#
        #ui.field("Seconds before it can be sent", ui.input("minSeconds", s.minSeconds, { type: "number", class: "short", min: 0 }), "Robots send forms instantly.", "f-minSeconds")#
      </section>
      <button class="btn primary" type="submit">Save form</button>
      <cfif f.id><a class="btn ghost" href="entries.cfm?form=#f.id#">Entries</a></cfif>
    </aside>
  </div>
</form>
</cfoutput>
<cfinclude template="_footer.cfm">
