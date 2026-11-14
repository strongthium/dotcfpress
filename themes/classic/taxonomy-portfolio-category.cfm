<!--- A portfolio category: its projects (and those of the categories under it), with filters for those. --->
<cfset t = dp.term()>
<cfoutput>
#dp.partial("title-area", { title: dp.archiveTitle(), lede: dp.archiveDescription() })#
<section class="listing wrap" aria-label="Projects">
  #dp.app().elements.scPortfolio({ category: t.slug, filter: "yes", type: dp.setting("portfolioListType"), columns: dp.setting("portfolioColumns"), count: 300, show: 12, more: "yes", details: "category" })#
</section>
</cfoutput>
