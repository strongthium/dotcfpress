<cfinclude template="_boot.cfm">
<cfscript>
ui.require("themes");
pageTitle = "Menus";
nav = "menus";
locations = app.themes.info(app.themes.active()).menus;
if (structIsEmpty(locations)) locations = { primary: "Main menu", footer: "Footer menu" };

/** Menu items as posted (a tree), kept to what a menu item may hold; three levels at most. */
function cleanItems(any items, numeric depth = 0) {
    var clean = [];
    if (!isArray(arguments.items) || arguments.depth > 2) return clean;
    for (var i in arguments.items) {
        if (!isStruct(i) || !len(trim(i.label ?: ""))) continue;
        var entry = { "label": left(trim(i.label), 100), "newTab": (i.newTab ?: false) == true };
        if (val(i.postId ?: 0)) entry["postId"] = val(i.postId);
        else if (val(i.termId ?: 0)) entry["termId"] = val(i.termId);
        else entry["url"] = left(trim(i.url ?: ""), 500);
        var children = cleanItems(i.children ?: [], arguments.depth + 1);
        if (arrayLen(children)) entry["children"] = children;
        arrayAppend(clean, entry);
    }
    return clean;
}

/** Stored items with their keys spelled one way, whatever case they were stored in. */
function normalItems(any items) {
    var out = [];
    for (var i in (isArray(arguments.items) ? arguments.items : [])) {
        arrayAppend(out, { "label": i.label ?: "", "url": i.url ?: "", "postId": val(i.postId ?: 0), "termId": val(i.termId ?: 0),
            "newTab": (i.newTab ?: false) == true, "children": normalItems(i.children ?: []) });
    }
    return out;
}

if (cgi.request_method == "POST") {
    for (loc in locations) app.options.set("menus." & loc, cleanItems(app.util.fromJson(form["menu_" & loc] ?: "[]", [])));
    ui.redirect("menus.cfm", "Menus saved.");
}
posts = app.content.listPosts({ type: "public", perPage: 1000, order: "p.type, p.title" }).items;
terms = [];
for (tx in app.types.taxonomyList()) if (tx.public && tx.key != "tag") for (t in app.content.listTerms(tx.key)) arrayAppend(terms, { id: t.id, title: t.name, tax: tx.key });
menuJson = {};
for (loc in locations) menuJson[loc] = serializeJSON(normalItems(app.options.get("menus." & loc, [])));
sources = app.util.js({
    pages: arrayMap(posts, function(p) { return { id: p.id, title: p.title, type: p.type }; }),
    categories: terms
});
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<form method="post" data-menus>
  #ui.csrfField()#
  <script type="application/json" data-menu-sources>#sources#</script>
  <div class="menu-designer">
    <aside class="menu-sources" data-menu-add aria-label="Add to the menu">
      <details open data-source-list="page">
        <summary>Pages</summary>
        <input type="search" placeholder="Search pages" aria-label="Search pages">
        <ul></ul>
        <button class="btn small" type="button" data-add-selected>Add to menu</button>
      </details>
      <details data-source-list="post">
        <summary>Posts</summary>
        <input type="search" placeholder="Search posts" aria-label="Search posts">
        <ul></ul>
        <button class="btn small" type="button" data-add-selected>Add to menu</button>
      </details>
      <details data-source-list="project">
        <summary>Portfolio projects</summary>
        <input type="search" placeholder="Search projects" aria-label="Search projects">
        <ul></ul>
        <button class="btn small" type="button" data-add-selected>Add to menu</button>
      </details>
      <details data-source-list="portfolio-category">
        <summary>Portfolio categories</summary>
        <input type="search" placeholder="Search portfolio categories" aria-label="Search portfolio categories">
        <ul></ul>
        <button class="btn small" type="button" data-add-selected>Add to menu</button>
      </details>
      <details data-source-list="category">
        <summary>Categories</summary>
        <input type="search" placeholder="Search categories" aria-label="Search categories">
        <ul></ul>
        <button class="btn small" type="button" data-add-selected>Add to menu</button>
      </details>
      <details>
        <summary>Custom link</summary>
        <div class="field"><label for="f-link-label">Link text</label><input id="f-link-label" data-link-label placeholder="Shop"></div>
        <div class="field"><label for="f-link-url">Address</label><input id="f-link-url" data-link-url placeholder="/shop/ or https://…"></div>
        <button class="btn small" type="button" data-add-link>Add to menu</button>
      </details>
    </aside>

    <section class="panel">
      <div class="menu-tabs" role="tablist" data-menu-tabs>
        <cfloop collection="#locations#" item="loc"><button type="button" role="tab" data-menu-tab="#ui.attr(loc)#" aria-selected="false"><span data-name>#ui.e(locations[loc])#</span> <span data-count>0</span></button></cfloop>
      </div>
      <p class="muted small">Drag items to change their order; drag one to the right, under another, to make it a sub-item (a dropdown in the menu). Click an item to change its label or address.</p>
      <cfloop collection="#locations#" item="loc">
        <div data-menu="#ui.attr(loc)#" hidden>
          <input type="hidden" name="menu_#ui.attr(loc)#" value="#ui.attr(menuJson[loc])#" data-menu-json>
          <ol class="mt-list" data-menu-items aria-label="#ui.attr(locations[loc])#"></ol>
        </div>
      </cfloop>
      <div class="menu-actions"><button class="btn primary" type="submit">Save menus</button><span class="muted small">Every menu is saved at once.</span></div>
    </section>
  </div>
</form>
</cfoutput>
<cfinclude template="_footer.cfm">
