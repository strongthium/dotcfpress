<!---
  Photo header: the featured image across the page with the label, H1, introduction, service links and buttons on a
  light panel, then the maroon showroom band. args: title (escaped), eyebrow, lede, mediaId, links [{label, url}].
--->
<cfscript>
hrApp = dp.app();
hrPhone = trim(dp.setting("phone"));
hrTo = function(u) { u = trim(u); return reFindNoCase("^(https?:|mailto:|tel:)", u) ? dp.attr(u) : dp.link(u); };
hrMedia = hrApp.media.get(val(args.mediaId ?: 0));
</cfscript>
<cfoutput>
<section class="hero<cfif isNull(variables.hrMedia)> hero--plain</cfif>" aria-labelledby="page-title">
  <cfif not isNull(variables.hrMedia)>#hrApp.media.picture(hrMedia, { class: "hero__img", alt: "", sizes: "100vw", eager: true })#</cfif>
  <div class="container hero__content">
    <div class="hero__panel">
      <cfif len(trim(args.eyebrow ?: ""))><p class="hero__eyebrow">#dp.e(args.eyebrow)#</p></cfif>
      <h1 id="page-title">#args.title#</h1>
      <cfif len(trim(args.lede ?: ""))><p class="hero__lede">#dp.e(args.lede)#</p></cfif>
      <cfif isArray(args.links ?: "") and arrayLen(args.links)>
        <ul class="hero__links"><cfloop array="#args.links#" item="hrLink"><li><a href="#hrTo(hrLink.url)#">#dp.e(hrLink.label)#</a></li></cfloop></ul>
      </cfif>
      <div class="hero__actions">
        <cfif len(trim(dp.setting("heroButton")))><a class="btn btn--gold" href="#hrTo(dp.setting('heroButtonUrl'))#">#dp.e(dp.setting("heroButton"))#</a></cfif>
        <cfif len(hrPhone)><a class="btn btn--outline-light" href="tel:#reReplace(hrPhone, '[^0-9+]', '', 'all')#">#trim(hrApp.hooks.doShortcodes(' [sr_icon name="phone"]'))# #dp.e(hrPhone)#</a></cfif>
      </div>
    </div>
  </div>
</section>
<cfif len(trim(dp.setting("showroomText")))>
<div class="container cta-band-wrap">
  <div class="cta-band">
    <p>#dp.e(dp.setting("showroomText"))#</p>
    <cfif len(trim(dp.setting("mapUrl"))) and len(trim(dp.setting("showroomLink")))><a class="btn btn--outline-light" href="#hrTo(dp.setting('mapUrl'))#" rel="noopener" target="_blank">#dp.e(dp.setting("showroomLink"))#</a></cfif>
  </div>
</div>
</cfif>
</cfoutput>
