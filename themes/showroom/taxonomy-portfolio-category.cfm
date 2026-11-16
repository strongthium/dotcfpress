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
</cfscript>
<cfoutput>
#dp.partial("page-head", { title: dp.archiveTitle(), eyebrow: "Portfolio", intro: tpTerm.description, trail: tpTrail })#
<section class="section sr-portfolio" aria-label="Projects">
  <div class="container">
    #dp.app().elements.scPortfolio({ category: tpTerm.slug, filter: "yes", type: "standard", columns: 3, count: 500, show: 12, more: "yes", ratio: "landscape", details: "category", order: "menu" })#
  </div>
</section>
</cfoutput>
