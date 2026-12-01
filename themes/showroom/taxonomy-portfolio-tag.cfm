<!--- A portfolio tag: its projects (filters by portfolio category), then the other tags to explore. --->
<cfscript>
ptTerm = dp.term();
ptPortfolio = val(dp.setting("portfolioPage")) ? dp.app().content.getPost(val(dp.setting("portfolioPage"))) : javacast("null", "");
ptTrail = [ { name: isNull(variables.ptPortfolio) ? "Portfolio" : dp.title(ptPortfolio), url: isNull(variables.ptPortfolio) ? dp.link("/portfolio-item/") : dp.permalink(ptPortfolio) },
            { name: dp.e(ptTerm.name), url: "" } ];
// Tags with projects, this one marked: every tag page links to the others.
ptTags = arrayFilter(dp.app().content.listTerms("portfolio-tag", true), function(t) { return t.post_count > 0; });
// A page of 12 projects at a time: /<address>/page/2/ and on.
pfBox = dp.app().elements.portfolioPaged({ tag: ptTerm.slug, filter: "yes", type: "standard", columns: 3, count: 500, show: 12, ratio: "landscape", details: "category", order: "menu", page: dp.pageNumber(), base: dp.pageBase() });
dp.paging(pfBox.pages);
</cfscript>
<cfoutput>
#dp.partial("page-head", { title: dp.archiveTitle(), eyebrow: "Portfolio", intro: ptTerm.description, trail: ptTrail })#
<section class="section sr-portfolio" aria-label="Projects">
  <div class="container">
    #pfBox.html#
  </div>
</section>
<cfif arrayLen(ptTags) gt 1>
<nav class="section sr-tag-cloud" aria-labelledby="pt-more">
  <div class="container">
    <h2 id="pt-more">Explore more projects</h2>
    <ul class="tag-list"><cfloop array="#ptTags#" item="ptT"><li><a href="#dp.app().router.termUrl(ptT)#"<cfif ptT.id eq ptTerm.id> aria-current="page"</cfif>>#dp.e(ptT.name)#</a></li></cfloop></ul>
  </div>
</nav>
</cfif>
</cfoutput>
