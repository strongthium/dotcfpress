<cfoutput>
<cfif dp.type() eq "home" and dp.ctx().pagination.page eq 1>
  <section class="hero wrap">
    <h1>#dp.site("title")#</h1>
    <p class="lede">#len(dp.setting("heroText")) ? dp.e(dp.setting("heroText")) : dp.site("tagline")#</p>
  </section>
<cfelseif dp.type() eq "posts">
  <header class="page-header wrap"><h1>#dp.title()#</h1></header>
<cfelseif dp.isArchive() or dp.isSearch()>
  <header class="page-header wrap">
    #dp.breadcrumbs()#
    <h1>#dp.archiveTitle()#</h1>
    <cfif len(dp.archiveDescription())><p class="lede">#dp.archiveDescription()#</p></cfif>
    <cfif dp.isSearch()>#dp.searchForm()#</cfif>
  </header>
<cfelse>
  <header class="page-header wrap"><h1 class="visually-hidden">#dp.site("title")#</h1></header>
</cfif>

<div class="wrap">
  <cfif dp.hasPosts()>
    <div class="post-grid">
      <cfloop array="#dp.posts()#" item="p">
        #dp.partial("post-card", { post: p })#
      </cfloop>
    </div>
    #dp.pagination()#
  <cfelse>
    <div class="empty">
      <cfif dp.isSearch()>
        <p>Nothing matched your search. Try other words.</p>
      <cfelse>
        <p>There is nothing here yet.</p>
      </cfif>
    </div>
  </cfif>
</div>
</cfoutput>
