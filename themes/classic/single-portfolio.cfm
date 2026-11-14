<!--- A portfolio project, in its own layout (its Layout panel) or the theme's (Appearance, Customize, Portfolio). --->
<cfset pj = dp.post()>
<cfset layouts = "small-slider,small-images,big-slider,big-images,gallery,split,fullscreen,custom">
<cfset chosen = dp.meta("layout")>
<cfset style = listFind(layouts, chosen) ? chosen : (listFind(layouts, dp.setting("portfolioLayout")) ? dp.setting("portfolioLayout") : "small-slider")>
<cfset images = dp.gallery()>
<cfif not arrayLen(images) and dp.hasFeaturedImage()><cfset images = [dp.app().media.get(val(pj.featured_media_id))]></cfif>
<cfoutput>
<article class="project project-#style#">
<cfswitch expression="#style#">
  <cfcase value="small-slider,small-images">
    <div class="project-columns wrap">
      <div class="project-media">#dp.partial("project-media", { images: images, style: style eq "small-slider" ? "slider" : "stack" })#</div>
      <aside class="project-side"><div class="project-sticky">#dp.breadcrumbs()##dp.partial("project-info", { post: pj })#</div></aside>
    </div>
  </cfcase>
  <cfcase value="big-slider,big-images,gallery">
    <div class="project-wide<cfif style neq 'gallery'> is-full</cfif>">
      #dp.partial("project-media", { images: images, style: style eq "big-slider" ? "slider" : (style eq "gallery" ? "grid" : "stack"), sizes: "100vw" })#
    </div>
    <div class="project-below wrap">
      #dp.breadcrumbs()#
      #dp.partial("project-info", { post: pj })#
    </div>
  </cfcase>
  <cfcase value="split">
    <div class="project-split">
      <div class="project-media">#dp.partial("project-media", { images: images, style: "stack", sizes: "(min-width: 62rem) 50vw, 100vw" })#</div>
      <aside class="project-side"><div class="project-sticky">#dp.breadcrumbs()##dp.partial("project-info", { post: pj })#</div></aside>
    </div>
  </cfcase>
  <cfcase value="fullscreen">
    <div class="project-fullscreen">
      #dp.partial("project-media", { images: images, style: "slider", sizes: "100vw" })#
      <div class="project-fullscreen-info"><div class="wrap">#dp.partial("project-info", { post: pj, content: false })#</div></div>
    </div>
    <div class="project-below wrap"><div class="entry-content">#dp.content()#</div></div>
  </cfcase>
  <cfdefaultcase>
    <h1 class="visually-hidden">#dp.title()#</h1>
    <div class="entry-content is-full wrap">#dp.content()#</div>
  </cfdefaultcase>
</cfswitch>
#dp.partial("project-nav")#
</article>
<cfif dp.setting("portfolioRelated")>
  <cfset more = dp.related(pj, 4)>
  <cfif arrayLen(more)>
    <section class="related wrap" aria-labelledby="related-projects">
      <h2 id="related-projects" class="section-title">More projects</h2>
      <div class="projects layout-grid" style="--cols:4"><cfloop array="#more#" item="r">#dp.partial("card", { post: r, sizes: "(min-width: 75rem) 18rem, 50vw" })#</cfloop></div>
    </section>
  </cfif>
</cfif>
</cfoutput>
