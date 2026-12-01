<!--- A client review as a quote card. args: post (a review post or a testimonial), words, link (show "Read the full review"). --->
<cfscript>
qcPost = args.post;
qcRole = trim(dp.meta("role", qcPost, ""));
qcStars = min(5, val(dp.meta("rating", qcPost, 0)));
</cfscript>
<cfoutput>
<figure class="quote-card">
  <svg class="quote-card__mark" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M6 17h3l2-4V7H5v6h3zm8 0h3l2-4V7h-6v6h3z"/></svg>
  <cfif qcStars gt 0><p class="quote-card__stars" role="img" aria-label="Rated #qcStars# out of 5">#repeatString("★", qcStars)#<span class="quote-card__stars-off">#repeatString("★", 5 - qcStars)#</span></p></cfif>
  <blockquote><p>#dp.excerpt(qcPost, val(args.words ?: 60))#</p></blockquote>
  <figcaption><cite>#dp.title(qcPost)#</cite><cfif len(qcRole)><span class="quote-card__role">#dp.e(qcRole)#</span></cfif>
    <cfif (args.link ?: false) and qcPost.type eq "post"><span class="quote-card__links"><a href="#dp.permalink(qcPost)#">Read the full review<span class="visually-hidden"> from #dp.title(qcPost)#</span></a></span></cfif>
  </figcaption>
</figure>
</cfoutput>
