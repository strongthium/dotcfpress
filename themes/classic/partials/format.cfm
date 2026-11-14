<!--- What a post's format puts first: the quote, the video, the gallery, the link. args.post, args.compact (in listings). --->
<cfset fp = args.post>
<cfset fmt = dp.format(fp)>
<cfoutput>
<cfswitch expression="#fmt#">
  <cfcase value="quote">
    <figure class="format-quote">
      <blockquote>#(args.compact ?: false) ? dp.excerpt(fp, 60) : dp.content(fp)#</blockquote>
      <cfif len(dp.meta("quoteAuthor", fp))><figcaption>#dp.e(dp.meta("quoteAuthor", fp))#</figcaption></cfif>
    </figure>
  </cfcase>
  <cfcase value="video,audio">
    <cfset vurl = trim(dp.meta("videoUrl", fp))>
    <cfif len(vurl)>
      <cfset yt = reMatchNoCase("(youtube\.com/watch\?v=|youtu\.be/|youtube\.com/embed/)[A-Za-z0-9_-]+", vurl)>
      <cfif arrayLen(yt)>#dp.app().hooks.doShortcodes('[youtube id="' & reReplace(yt[1], "^.*[/=]", "") & '" title="' & dp.attr(fp.title) & '"]')#
      <cfelseif reFindNoCase("vimeo\.com/(video/)?\d+", vurl)><div class="dp-embed"><iframe src="https://player.vimeo.com/video/#reReplace(vurl, '^.*/(\d+).*$', '\1')#?dnt=1" title="#dp.attr(fp.title)#" loading="lazy" allowfullscreen></iframe></div>
      <cfelseif fmt eq "audio"><audio class="format-audio" src="#dp.attr(vurl)#" controls preload="none"></audio>
      <cfelse><video class="format-video" src="#dp.attr(vurl)#" controls preload="metadata" playsinline></video></cfif>
    </cfif>
  </cfcase>
  <cfcase value="gallery">
    #dp.partial("project-media", { images: dp.gallery(fp), style: "slider", sizes: "(min-width: 75rem) 72rem, 100vw" })#
  </cfcase>
  <cfcase value="link">
    <cfif len(dp.meta("linkUrl", fp))><p class="format-link"><a href="#dp.attr(dp.meta('linkUrl', fp))#" rel="noopener" target="_blank">#dp.e(reReplace(dp.meta("linkUrl", fp), "^https?://(www\.)?", ""))# ↗</a></p></cfif>
  </cfcase>
</cfswitch>
</cfoutput>
