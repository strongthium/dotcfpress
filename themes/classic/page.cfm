<cfoutput>
<article class="entry entry-page">
  #dp.partial("title-area", { title: dp.title(), post: dp.post() })#
  <div class="entry-body wrap">
    <cfif dp.hasFeaturedImage() and not dp.setting("titleImage")><figure class="entry-image">#dp.featuredImage(dp.post(), { eager: true })#</figure></cfif>
    <div class="entry-content">#dp.content()#</div>
  </div>
</article>
</cfoutput>
