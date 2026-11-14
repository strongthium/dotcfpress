<cfoutput>
<article class="entry page">
  <header class="entry-header wrap narrow">
    <cfif not dp.isFront()>#dp.breadcrumbs()#</cfif>
    <h1 class="entry-title">#dp.title()#</h1>
  </header>
  <cfif dp.hasFeaturedImage()>
    <div class="entry-image wrap">#dp.featuredImage(dp.post(), { eager: true })#</div>
  </cfif>
  <div class="entry-content wrap narrow">
    #dp.content()#
  </div>
</article>
</cfoutput>
