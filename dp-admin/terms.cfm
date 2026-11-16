<cfinclude template="_boot.cfm">
<cfscript>
ui.require("terms");
pageTitle = "Categories & tags";
nav = "terms";
tax = lCase(url.tax ?: (form.taxonomy ?: "category"));
if (!app.types.taxonomyExists(tax)) tax = "category";
taxInfo = app.types.taxonomy(tax);
errors = [];
if (cgi.request_method == "POST") {
    try {
        if ((form.action ?: "") == "delete") {
            app.content.deleteTerm(val(form.id));
            ui.redirect("terms.cfm?tax=#tax#", "Deleted.");
        }
        if (val(form.parent_id ?: 0) && val(form.parent_id) == val(form.id ?: 0)) throw(type = "DotCFPress.Invalid", message = "A category can't be its own parent.");
        app.content.saveTerm({ id: val(form.id ?: 0), taxonomy: tax, name: form.name ?: "", slug: form.slug ?: "", description: form.description ?: "", parent_id: taxInfo.hierarchical ? val(form.parent_id ?: 0) : 0 });
        ui.redirect("terms.cfm?tax=#tax#", "Saved.");
    } catch (any e) {
        arrayAppend(errors, e.message);
    }
}
terms = taxInfo.hierarchical ? app.content.termTree(tax, true) : app.content.listTerms(tax, true);
editing = val(url.edit ?: 0) ? app.content.getTermById(val(url.edit)) : javacast("null", "");
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<nav class="tabs" aria-label="Kind">
  <cfloop array="#app.types.taxonomyList()#" item="tx"><a href="terms.cfm?tax=#tx.key#"<cfif tax eq tx.key> aria-current="page"</cfif>>#ui.e(tx.label)#</a></cfloop>
</nav>
<cfloop array="#errors#" item="err">#ui.notice(ui.e(err), "bad")#</cfloop>
<div class="columns">
  <section class="panel">
    <h2>#isNull(variables.editing) ? "Add a " & lCase(taxInfo.singular) : "Edit " & ui.e(editing.name)#</h2>
    <form method="post" class="stack">
      #ui.csrfField()#
      <input type="hidden" name="taxonomy" value="#tax#">
      <input type="hidden" name="id" value="#isNull(variables.editing) ? 0 : editing.id#">
      #ui.field("Name", ui.input("name", isNull(variables.editing) ? "" : editing.name, { required: true }), "", "f-name")#
      #ui.field("Address", ui.input("slug", isNull(variables.editing) ? "" : editing.slug), "Empty: made from the name.", "f-slug")#
      <cfif taxInfo.hierarchical>
        <cfset parentOptions = [{ value: 0, label: "(none)" }]>
        <cfloop array="#app.content.termTree(tax)#" item="pt"><cfif isNull(variables.editing) or pt.id neq editing.id><cfset arrayAppend(parentOptions, { value: pt.id, label: repeatString("— ", pt.depth) & pt.name })></cfif></cfloop>
        #ui.field("Parent", ui.select("parent_id", parentOptions, isNull(variables.editing) ? 0 : val(editing.parent_id)), "Listings of the parent include what is under it.", "f-parent_id")#
      </cfif>
      #ui.field("Description", ui.textarea("description", isNull(variables.editing) ? "" : editing.description), "Shown on its page and used as its meta description.", "f-description")#
      <div class="row"><button class="btn primary" type="submit">Save</button><cfif not isNull(variables.editing)><a class="btn ghost" href="terms.cfm?tax=#tax#">Cancel</a></cfif></div>
    </form>
  </section>
  <section class="panel">
    <table class="table">
      <thead><tr><th>Name</th><th>Address</th><th>Items</th><th><span class="visually-hidden">Actions</span></th></tr></thead>
      <tbody>
      <cfloop array="#terms#" item="t">
        <tr>
          <td data-label="Name"><a href="terms.cfm?tax=#tax#&edit=#t.id#" style="padding-left:#(t.depth ?: 0) * 1.1#rem">#ui.e(t.name)#</a></td>
          <td data-label="Address"><cfif taxInfo.public><a href="#ui.attr(app.router.termUrl(t))#" target="_blank" rel="noopener">#ui.e(app.router.termUrl(t))#</a><cfelse><span class="muted">No page of its own</span></cfif></td>
          <td data-label="Posts">#t.post_count#</td>
          <td class="actions"><form method="post">#ui.csrfField()#<input type="hidden" name="taxonomy" value="#tax#"><input type="hidden" name="id" value="#t.id#"><button class="btn small ghost danger" name="action" value="delete" data-confirm="Delete #ui.attr(t.name)#? Posts keep everything else.">Delete</button></form></td>
        </tr>
      </cfloop>
      </tbody>
    </table>
    <cfif not arrayLen(terms)><p class="muted">None yet.</p></cfif>
  </section>
</div>
</cfoutput>
<cfinclude template="_footer.cfm">
