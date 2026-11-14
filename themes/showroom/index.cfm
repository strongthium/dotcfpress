<!--- Every listing without a template of its own: categories, tags, authors, search, and the posts page. --->
<cfscript>
ixApp = dp.app();
ixFeedback = trim(dp.setting("feedbackCategory"));
ixIsReviews = dp.type() eq "category" and dp.term().slug eq ixFeedback;
ixTitle = dp.isArchive() or dp.isSearch() ? dp.archiveTitle() : (structKeyExists(dp.ctx(), "post") and isStruct(dp.ctx().post) ? dp.title() : dp.site("title"));
ixIntro = "";
if (listFind("category,tag,taxonomy", dp.type())) ixIntro = ixApp.util.stripHtml(dp.term().description ?: "");
ixKind = function(p) {
    if (p.type eq "portfolio") return "project";
    if (p.type eq "post") for (var t in ixApp.content.termsOf(p.id, "category")) if (t.slug eq ixFeedback) return "testimonial";
    return p.type eq "post" ? "article" : p.type;
};
</cfscript>
<cfoutput>
#dp.partial("page-head", { title: ixTitle, eyebrow: dp.type() eq "category" ? (ixIsReviews ? "Client reviews" : "Category") : "", intro: ixIntro })#
<section class="section section--alt" aria-label="#dp.isSearch() ? 'Search results' : 'Posts'#">
  <div class="container">
    <cfif dp.isSearch()><div class="search-again">#dp.searchForm("Search the site")#</div></cfif>
    <cfif dp.hasPosts()>
      <cfif ixIsReviews>
        <div class="quote-grid"><cfloop array="#dp.posts()#" item="ixItem">#dp.partial("quote-card", { post: ixItem, words: 70, link: true })#</cfloop></div>
      <cfelse>
        <div class="post-grid"><cfloop array="#dp.posts()#" item="ixItem">#dp.partial("post-card", { post: ixItem, kind: ixKind(ixItem) })#</cfloop></div>
      </cfif>
      #dp.pagination("Newer", "Older")#
    <cfelse>
      <p class="empty-state">#dp.isSearch() ? "Nothing matched your search. Try other words, or call us: we're happy to help." : "There is nothing here yet."#</p>
    </cfif>
  </div>
</section>
</cfoutput>
