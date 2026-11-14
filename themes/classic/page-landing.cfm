<!--- No title band: the page builder's first section (a hero) sits under the header. --->
<cfoutput>
<article class="entry entry-landing">
  <h1 class="visually-hidden">#dp.title()#</h1>
  <cfif dp.hasFeaturedImage() and not find('class="dpb-', dp.post().content)>
    <div class="landing-image">#dp.featuredImage(dp.post(), { eager: true, sizes: "100vw" })#</div>
  </cfif>
  <div class="entry-content is-full wrap">#dp.content()#</div>
</article>
</cfoutput>
