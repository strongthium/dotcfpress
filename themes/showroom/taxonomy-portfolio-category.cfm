<!--- A portfolio category: its projects (and those under it), with filters for the categories under it. --->
<cfscript>
tpTerm = dp.term();
tpPortfolio = val(dp.setting("portfolioPage")) ? dp.app().content.getPost(val(dp.setting("portfolioPage"))) : javacast("null", "");
tpTrail = [ { name: isNull(variables.tpPortfolio) ? "Portfolio" : dp.title(tpPortfolio), url: isNull(variables.tpPortfolio) ? dp.link("/portfolio-item/") : dp.permalink(tpPortfolio) } ];
if (val(tpTerm.parent_id)) {
    tpParent = dp.app().content.getTermById(val(tpTerm.parent_id));
    if (!isNull(variables.tpParent)) arrayAppend(tpTrail, { name: dp.e(tpParent.name), url: dp.app().router.termUrl(tpParent) });
}
arrayAppend(tpTrail, { name: dp.e(tpTerm.name), url: "" });
// A page of 12 projects at a time: /<address>/page/2/ and on.
pfBox = dp.app().elements.portfolioPaged({ category: tpTerm.slug, filter: "yes", type: "standard", columns: 3, count: 500, show: 12, ratio: "landscape", details: "category", order: "menu", page: dp.pageNumber(), base: dp.pageBase() });
dp.paging(pfBox.pages);
</cfscript>
<cfoutput>
#dp.partial("page-head", { title: dp.archiveTitle(), eyebrow: "Portfolio", intro: tpTerm.description, trail: tpTrail })#
<section class="section sr-portfolio" aria-label="Projects">
  <div class="container">
    #pfBox.html#
  </div>
</section>
</cfoutput>
