<!--- /portfolio-item/: every project, with filters by the top portfolio categories. --->
<cfoutput>
#dp.partial("page-head", { title: "Our Portfolio", intro: "Projects we have designed, built and installed for our clients." })#
<section class="section sr-portfolio" aria-label="Projects">
  <div class="container">
    #dp.app().elements.scPortfolio({ filter: "yes", type: "standard", columns: 3, count: 500, show: 12, more: "yes", ratio: "landscape", details: "category", order: "menu" })#
  </div>
</section>
</cfoutput>
