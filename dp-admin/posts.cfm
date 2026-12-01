<cfinclude template="_boot.cfm">
<cfscript>
type = app.types.exists(url.type ?: "post") ? lCase(url.type ?: "post") : "post";
typeInfo = app.types.get(type);
ui.require(type == "page" ? "pages" : "posts");
pageTitle = typeInfo.label;
nav = type == "page" ? "pages" : (type == "post" ? "posts" : "type-" & type);
// The first taxonomy of the type is shown in the list (categories for posts, portfolio categories for projects).
listTax = arrayLen(typeInfo.taxonomies) ? typeInfo.taxonomies[1] : "";
singular = lCase(typeInfo.singular);
// A column heading sorts the list (sort, dir); kept by the filters, the search, the pages and the row buttons.
sort = url.sort ?: "";
if (!listFind("title,status,reading,date", sort) && !(len(listTax) && sort == "terms:" & listTax)) sort = "";
dir = (url.dir ?: "") == "desc" ? "desc" : "asc";
keepSort = len(sort) ? "&sort=#encodeForURL(sort)#&dir=#dir#" : "";

if (cgi.request_method == "POST") {
    id = val(form.id ?: 0);
    p = app.content.getPost(id);
    if (!isNull(variables.p) && (ui.can("pages") || p.author_id == me.id)) {
        switch (form.action ?: "") {
            case "trash": app.content.setStatus(id, "trash"); ui.flash("Moved to the trash."); break;
            case "restore": app.content.setStatus(id, "draft"); ui.flash("Restored as a draft."); break;
            case "delete": app.content.deletePermanently(id); ui.flash("Deleted for good."); break;
            case "publish": app.content.setStatus(id, "published"); ui.flash("Published."); break;
            case "duplicate":
                copyId = app.content.duplicate(id, me.id);
                copy = app.content.getPost(copyId);
                ui.flash('Duplicated as a draft: <a href="edit.cfm?id=#copyId#">#ui.e(copy.title)#</a>.');
                break;
        }
    }
    location("posts.cfm?type=#type#&status=#encodeForURL(url.status ?: '')#&q=#encodeForURL(url.q ?: '')##keepSort#", false, 303);
}

status = listFind("published,draft,scheduled,trash", url.status ?: "") ? url.status : "any";
opts = { type: type, status: status, page: val(url.page ?: 1), perPage: 25, search: url.q ?: "", order: type == "page" ? "p.menu_order, p.title" : (type == "post" ? "p.updated_at DESC" : "p.menu_order, p.published_at DESC"), sort: sort, dir: dir };
if (!ui.can("pages")) opts.authorId = me.id;
result = app.content.listPosts(opts);
counts = app.content.counts(type);
listBase = "posts.cfm?type=#type#&status=#status#&q=#encodeForURL(url.q ?: '')#";
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<div class="toolbar">
  <nav class="filters" aria-label="Filter">
    <a href="posts.cfm?type=#type##keepSort#"<cfif status eq "any"> aria-current="true"</cfif>>All <span>#counts.all#</span></a>
    <a href="posts.cfm?type=#type#&status=published#keepSort#"<cfif status eq "published"> aria-current="true"</cfif>>Published <span>#counts.published#</span></a>
    <a href="posts.cfm?type=#type#&status=draft#keepSort#"<cfif status eq "draft"> aria-current="true"</cfif>>Drafts <span>#counts.draft#</span></a>
    <cfif type eq "post"><a href="posts.cfm?type=#type#&status=scheduled#keepSort#"<cfif status eq "scheduled"> aria-current="true"</cfif>>Scheduled <span>#counts.scheduled#</span></a></cfif>
    <a href="posts.cfm?type=#type#&status=trash#keepSort#"<cfif status eq "trash"> aria-current="true"</cfif>>Trash <span>#counts.trash#</span></a>
  </nav>
  <form class="row" method="get"><input type="hidden" name="type" value="#type#"><cfif len(sort)><input type="hidden" name="sort" value="#ui.attr(sort)#"><input type="hidden" name="dir" value="#dir#"></cfif><input type="search" name="q" value="#ui.attr(url.q ?: '')#" placeholder="Search" aria-label="Search"><button class="btn small ghost">Search</button></form>
  <a class="btn primary" href="edit.cfm?type=#type#">New #singular#</a>
</div>
<cfif arrayLen(result.items)>
<table class="table">
  <thead><tr>#ui.sortHeader("Title", "title", sort, dir, listBase)##ui.sortHeader("Status", "status", sort, dir, listBase)#<cfif len(listTax)>#ui.sortHeader(app.types.taxonomy(listTax).label, "terms:" & listTax, sort, dir, listBase)#</cfif>#ui.sortHeader("Reading", "reading", sort, dir, listBase)##ui.sortHeader("Date", "date", sort, dir, listBase, "desc")#<th><span class="visually-hidden">Actions</span></th></tr></thead>
  <tbody>
  <cfloop array="#result.items#" item="p">
    <tr>
      <td data-label="Title"><a class="strong" href="edit.cfm?id=#p.id#">#ui.e(len(p.title) ? p.title : "(no title)")#</a><cfif typeInfo.public><div class="muted small">#ui.e(app.router.postPath(p))#</div></cfif></td>
      <td data-label="Status">#ui.statusBadge(p)#</td>
      <cfif len(listTax)><td data-label="#ui.attr(app.types.taxonomy(listTax).label)#">#ui.e(arrayToList(arrayMap(app.content.termsOf(p.id, listTax), function(t) { return t.name; }), ", "))#</td></cfif>
      <td data-label="Reading"><cfif p.word_count gt 0>#p.reading_minutes# min · #ui.e(p.reading_level)#</cfif></td>
      <td data-label="Date" class="nowrap">#ui.when(len(p.published_at) ? p.published_at : p.updated_at)#</td>
      <td class="actions">
        <form method="post">#ui.csrfField()#<input type="hidden" name="id" value="#p.id#">
          <cfif p.status eq "trash">
            <button class="btn small ghost" name="action" value="restore">Restore</button>
            <button class="btn small ghost danger" name="action" value="delete" data-confirm="Delete “#ui.attr(p.title)#” for good?">Delete</button>
          <cfelse>
            <cfif p.status eq "published" and not app.router.isFuture(p) and typeInfo.public><a class="btn small ghost" href="#ui.attr(app.router.postUrl(p))#" target="_blank" rel="noopener">View</a>
            <cfelseif p.status eq "draft"><button class="btn small ghost" name="action" value="publish">Publish</button></cfif>
            <button class="btn small ghost" name="action" value="duplicate" title="Make a draft copy of “#ui.attr(p.title)#”">Duplicate</button>
            <button class="btn small ghost danger" name="action" value="trash">Trash</button>
          </cfif>
        </form>
      </td>
    </tr>
  </cfloop>
  </tbody>
</table>
#ui.pager(val(url.page ?: 1), result.pages, listBase & keepSort)#
<cfelse>
  <div class="empty-state"><p>Nothing here yet.</p><a class="btn primary" href="edit.cfm?type=#type#">Add the first #singular#</a></div>
</cfif>
</cfoutput>
<cfinclude template="_footer.cfm">
