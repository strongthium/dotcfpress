<!--- A project's images: args.images (media records), args.style (slider, stack, grid), args.sizes. --->
<cfset imgs = args.images>
<cfset sz = args.sizes ?: "(min-width: 62rem) 66vw, 100vw">
<cfoutput>
<cfif not arrayLen(imgs)>
<cfelseif args.style eq "slider" and arrayLen(imgs) gt 1>
  <!--- The frame takes the first image's shape (3:2 when it has none); every slide shows in it. --->
  <cfset first = imgs[1]>
  <cfset ratio = val(first.width) and val(first.height) ? "#first.width# / #first.height#" : "3 / 2">
  <cfset seconds = val(dp.setting("projectSliderSeconds"))>
  <cfset seconds = seconds gt 0 ? min(30, max(2, seconds)) : 5>
  <div class="project-slider dp-slider fit-#dp.setting('projectSliderFit') eq 'cover' ? 'cover' : 'contain'#" data-dp-slider data-per-view="1" data-arrows-only<cfif dp.setting("projectSliderAutoplay") neq false> data-autoplay="#seconds * 1000#"</cfif> style="--slide-ratio: #ratio#">
    <cfset n = 0><div class="dp-slides"><cfloop array="#imgs#" item="m"><cfset n = n + 1><figure class="dp-slide">#dp.image(m, { sizes: sz, eager: n eq 1 })#<cfif len(m.caption)><figcaption>#dp.e(m.caption)#</figcaption></cfif></figure></cfloop></div>
  </div>
<cfelseif args.style eq "grid">
  <div class="project-grid"><cfloop array="#imgs#" item="m"><a href="#dp.imageUrl(m)#" class="project-grid-item">#dp.image(m, { sizes: "(min-width: 62rem) 33vw, 50vw" })#</a></cfloop></div>
<cfelse>
  <cfset n = 0><div class="project-stack"><cfloop array="#imgs#" item="m"><cfset n = n + 1><figure>#dp.image(m, { sizes: sz, eager: n eq 1 })#<cfif len(m.caption)><figcaption>#dp.e(m.caption)#</figcaption></cfif></figure></cfloop></div>
</cfif>
</cfoutput>
