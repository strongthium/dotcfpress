<cfoutput>
<article class="entry page page-landing">
  <h1 class="visually-hidden">#dp.title()#</h1>
  <cfif dp.hasFeaturedImage()>
    <div class="landing-image">#dp.featuredImage(dp.post(), { eager: true, sizes: "100vw" })#</div>
  </cfif>
  <div class="entry-content wrap">
    #dp.content()#
  </div>
</article>
</cfoutput>
