<!--- A project as a photo tile with its name over a dark fade. args: post, sizes, heading (h2/h3). --->
<cfscript>
ptPost = args.post;
ptTag = (args.heading ?: "h3") == "h2" ? "h2" : "h3";
ptCats = dp.app().content.termsOf(ptPost.id, "portfolio-category");
ptLabel = arrayLen(ptCats) ? ptCats[1].name : "";
for (ptCat in ptCats) if (val(ptCat.parent_id) == 0) ptLabel = ptCat.name;
ptSub = trim(dp.meta("subtitle", ptPost, ""));
</cfscript>
<cfoutput>
<article class="project">
  <cfif val(ptPost.featured_media_id)>#dp.image(val(ptPost.featured_media_id), { alt: "", sizes: args.sizes ?: "(max-width: 599px) 100vw, (max-width: 1023px) 50vw, 380px" })#</cfif>
  <a class="project__overlay" href="#dp.permalink(ptPost)#">
    <cfif len(ptLabel)><span>#dp.e(ptLabel)#</span></cfif>
    <#ptTag#>#dp.title(ptPost)#</#ptTag#>
    <cfif len(ptSub)><p>#dp.e(ptSub)#</p></cfif>
  </a>
</article>
</cfoutput>
