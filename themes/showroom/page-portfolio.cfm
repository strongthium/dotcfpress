<!--- Portfolio: the page's own text, then every project with filters by the top portfolio categories. --->
<cfscript>
// A page of 12 projects at a time: /<address>/page/2/ and on.
pfBox = dp.app().elements.portfolioPaged({ filter: "yes", type: "standard", columns: 3, count: 500, show: 12, ratio: "landscape", details: "category", order: "menu", page: dp.pageNumber(), base: dp.pageBase() });
dp.paging(pfBox.pages);
</cfscript>
<cfoutput>
<article aria-labelledby="page-title">
  #dp.partial("page-head", { title: dp.title(), intro: dp.post().excerpt })#
  <cfif dp.hasContent()><div class="entry-builder entry-builder--padded">#dp.content()#</div></cfif>
  <section class="section sr-portfolio" aria-label="Projects">
    <div class="container">
      #pfBox.html#
    </div>
  </section>
</article>
</cfoutput>
