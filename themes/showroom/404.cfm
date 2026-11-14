<!--- Not found: a way back to the main sections and a search. --->
<cfoutput>
#dp.partial("page-head", { title: "Page Not Found", intro: "The page you were looking for has moved or no longer exists.", trail: [] })#
<section class="section error-404">
  <div class="container empty-state">
    <p>Try a search, or start from one of these pages.</p>
    #dp.searchForm("Search the site")#
    <p class="section-more"><a class="btn btn--dark" href="#dp.link('/')#">Back to the home page</a></p>
  </div>
</section>
</cfoutput>
