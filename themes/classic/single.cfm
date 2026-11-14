<!--- A post, in the layout chosen in the theme's settings: standard, big image, or split (text beside the images). --->
<cfset entry = dp.post()>
<cfset style = listFind("standard,wide,split", dp.setting("singleLayout")) ? dp.setting("singleLayout") : "standard">
<cfset cats = dp.categories()>
<cfset fmt = dp.format()>
<cfset eyebrow = "">
<cfloop array="#cats#" item="c"><cfset eyebrow &= '<a href="#c.url#">#c.name#</a> '></cfloop>
<cfoutput>
<article class="entry entry-#style#">
<cfif style eq "split">
  <div class="split wrap">
    <div class="split-text">
      <div class="split-sticky">
        #dp.breadcrumbs()#
        <cfif len(eyebrow)><p class="eyebrow">#eyebrow#</p></cfif>
        <h1 class="entry-title">#dp.title()#</h1>
        #dp.partial("meta", { post: entry })#
        <div class="entry-content">
          #dp.hook("before_content", { post: entry })#
          #dp.content()#
          #dp.hook("after_content", { post: entry })#
        </div>
        #dp.partial("entry-footer", { post: entry })#
      </div>
    </div>
    <div class="split-media">
      <cfif dp.hasFeaturedImage()>#dp.featuredImage(entry, { eager: true, sizes: "(min-width: 62rem) 55vw, 100vw" })#</cfif>
    </div>
  </div>
<cfelseif style eq "wide">
  <header class="wide-hero<cfif dp.hasFeaturedImage()> has-image</cfif>">
    <cfif dp.hasFeaturedImage()>#dp.featuredImage(entry, { eager: true, sizes: "100vw" })#</cfif>
    <div class="wide-hero-text wrap">
      <cfif len(eyebrow)><p class="eyebrow">#eyebrow#</p></cfif>
      <h1 class="entry-title">#dp.title()#</h1>
      #dp.partial("meta", { post: entry })#
    </div>
  </header>
  <div class="entry-body wrap">
    #dp.breadcrumbs()#
    <div class="entry-content">
      #dp.hook("before_content", { post: entry })#
      #dp.content()#
      #dp.hook("after_content", { post: entry })#
    </div>
    #dp.partial("entry-footer", { post: entry })#
  </div>
<cfelse>
  #dp.partial("title-area", { title: dp.title(), eyebrow: eyebrow, extra: dp.partial("meta", { post: entry }) })#
  <div class="entry-body wrap">
    <cfif fmt neq "standard" and fmt neq "aside"><div class="entry-format format-#fmt#-wrap">#dp.partial("format", { post: entry })#</div></cfif>
    <cfif dp.hasFeaturedImage() and not listFind("video,gallery,quote,audio", fmt)><figure class="entry-image">#dp.featuredImage(entry, { eager: true, sizes: "(min-width: 75rem) 72rem, 100vw" })#</figure></cfif>
    <div class="entry-content">
      #dp.hook("before_content", { post: entry })#
      <cfif fmt neq "quote">#dp.content()#</cfif>
      #dp.hook("after_content", { post: entry })#
    </div>
    #dp.partial("entry-footer", { post: entry })#
  </div>
</cfif>
</article>
<cfif dp.setting("showRelated")>
  <cfset more = dp.related(entry, 3)>
  <cfif arrayLen(more)>
    <section class="related wrap" aria-labelledby="related-title">
      <h2 id="related-title" class="section-title">You may also like</h2>
      <div class="projects layout-grid" style="--cols:3"><cfloop array="#more#" item="r">#dp.partial("card", { post: r })#</cfloop></div>
    </section>
  </cfif>
</cfif>
</cfoutput>
