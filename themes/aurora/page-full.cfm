<cfoutput>
<article class="entry page page-full">
  <header class="entry-header wrap">
    #dp.breadcrumbs()#
    <h1 class="entry-title">#dp.title()#</h1>
  </header>
  <cfif dp.hasFeaturedImage()>
    <div class="entry-image wrap">#dp.featuredImage(dp.post(), { eager: true })#</div>
  </cfif>
  <div class="entry-content wrap">
    #dp.content()#
  </div>
</article>
</cfoutput>
