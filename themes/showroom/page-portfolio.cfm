<!--- Portfolio: the page's own text, then every project with filters by the top portfolio categories. --->
<cfoutput>
<article aria-labelledby="page-title">
  #dp.partial("page-head", { title: dp.title(), intro: dp.post().excerpt })#
  <cfif len(trim(dp.post().content))><div class="entry-builder entry-builder--padded">#dp.content()#</div></cfif>
  <section class="section sr-portfolio" aria-label="Projects">
    <div class="container">
      #dp.app().elements.scPortfolio({ filter: "yes", type: "standard", columns: 3, count: 500, show: 12, more: "yes", ratio: "landscape", details: "category", order: "menu" })#
    </div>
  </section>
</article>
</cfoutput>
