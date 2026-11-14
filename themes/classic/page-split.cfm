<cfoutput>
<article class="entry entry-split">
  <div class="split wrap">
    <div class="split-text">
      <div class="split-sticky">
        #dp.breadcrumbs()#
        <h1 class="entry-title">#dp.title()#</h1>
        <div class="entry-content">#dp.content()#</div>
      </div>
    </div>
    <div class="split-media">
      <cfif dp.hasFeaturedImage()>#dp.featuredImage(dp.post(), { eager: true, sizes: "(min-width: 62rem) 55vw, 100vw" })#</cfif>
    </div>
  </div>
</article>
</cfoutput>
