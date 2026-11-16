<!--- The title band of a page or listing: args.title (HTML, escaped), args.lede (optional), args.post (its featured image goes behind when the theme says so), args.eyebrow (optional HTML). --->
<cfset tp = args.post ?: "">
<cfset bg = "">
<cfif isStruct(tp) and dp.setting("titleImage") and dp.hasFeaturedImage(tp)>
  <cfset bgMedia = dp.app().media.get(val(tp.featured_media_id))>
  <cfif not isNull(variables.bgMedia)><cfset bg = reReplace(dp.app().media.fileUrl(bgMedia), "['()\s]", "", "all")></cfif>
</cfif>
<cfoutput>
<header class="title-area<cfif len(bg)> has-image</cfif>"<cfif len(bg)> style="--title-image:url('#dp.attr(bg)#')"</cfif>>
  <div class="wrap">
    <cfif not dp.isFront()>#dp.breadcrumbs()#</cfif>
    <cfif len(args.eyebrow ?: "")><p class="eyebrow">#args.eyebrow#</p></cfif>
    <h1>#args.title#</h1>
    <cfif len(args.lede ?: "")><p class="lede">#args.lede#</p></cfif>
    <cfif len(args.extra ?: "")>#args.extra#</cfif>
  </div>
</header>
</cfoutput>
