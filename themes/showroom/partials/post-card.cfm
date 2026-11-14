<!--- A blog-roll card with a badge for its kind (Project, Client review, Article). args: post, kind, sizes. --->
<cfscript>
pcPost = args.post;
pcKind = args.kind ?: "article";
pcBadges = { project: "Project", testimonial: "Client review", article: "Article" };
pcBadge = pcBadges[pcKind] ?: "Article";
pcImage = val(pcPost.featured_media_id) ? dp.image(val(pcPost.featured_media_id), { alt: "", sizes: args.sizes ?: "(max-width: 599px) 100vw, (max-width: 1023px) 50vw, 380px" }) : "";
pcSub = pcKind eq "project" ? trim(dp.meta("subtitle", pcPost, "")) : "";
</cfscript>
<cfoutput>
<article class="post-card post-card--#pcKind#<cfif not len(pcImage)> post-card--noimg</cfif>">
  <cfif len(pcImage)><div class="post-card__media">#pcImage#<span class="post-card__badge">#pcBadge#</span></div><cfelse><span class="post-card__badge">#pcBadge#</span></cfif>
  <div class="post-card__body">
    <cfif pcKind neq "project"><p class="post-card__meta"><time datetime="#dp.isoDate(pcPost)#">#dp.date(pcPost)#</time><cfif dp.readingTime(pcPost)> · #dp.readingTime(pcPost)# min read</cfif></p></cfif>
    <h2><a href="#dp.permalink(pcPost)#">#dp.title(pcPost)#</a></h2>
    <p>#len(pcSub) ? dp.e(pcSub) : dp.excerpt(pcPost, 24)#</p>
    <span class="post-card__more" aria-hidden="true">#pcKind eq "project" ? "View project" : "Read more"#</span>
  </div>
</article>
</cfoutput>
