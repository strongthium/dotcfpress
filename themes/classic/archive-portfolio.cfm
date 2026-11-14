<!--- Every project (/portfolio-item/), with filters by the top portfolio categories. --->
<cfoutput>
#dp.partial("title-area", { title: dp.archiveTitle() })#
<section class="listing wrap" aria-label="Projects">
  #dp.app().elements.scPortfolio({ filter: "yes", type: dp.setting("portfolioListType"), columns: dp.setting("portfolioColumns"), count: 300, show: 12, more: "yes", details: "category" })#
</section>
</cfoutput>
