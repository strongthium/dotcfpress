<cfset layoutName = listFind("grid,overlay,masonry,list", dp.setting("archiveLayout")) ? dp.setting("archiveLayout") : "grid">
<cfset cols = listFind("2,3,4", dp.setting("columns")) ? dp.setting("columns") : "3">
<cfoutput>
<cfif dp.type() eq "home">
  #dp.partial("title-area", { title: dp.site("title"), lede: dp.site("tagline") })#
<cfelseif dp.type() eq "posts">
  #dp.partial("title-area", { title: dp.title(), post: dp.post() })#
<cfelseif dp.isArchive() or dp.isSearch()>
  #dp.partial("title-area", { title: dp.archiveTitle(), lede: dp.archiveDescription(), extra: dp.isSearch() ? dp.searchForm() : "" })#
</cfif>
<section class="listing wrap" aria-label="Posts">
  <cfif dp.hasPosts()>
    <div class="projects layout-#layoutName#" style="--cols:#cols#" data-projects>
      <cfloop array="#dp.posts()#" item="p">
        #dp.partial("card", { post: p, excerpt: layoutName eq "list" })#
      </cfloop>
    </div>
    <div class="listing-more"<cfif dp.setting("loadMore")> data-load-more</cfif>>#dp.pagination("Previous", "Next")#</div>
  <cfelse>
    <p class="empty">#dp.isSearch() ? "Nothing matched your search. Try other words." : "There is nothing here yet."#</p>
  </cfif>
</section>
</cfoutput>
