<!---
  A post. Client reviews (posts in the reviews category) show as a review that leads to the Testimonials page; every
  other post is an article with its category, date, reading time, image, text and related articles.
--->
<cfscript>
sgApp = dp.app();
sgPost = dp.post();
sgFeedback = trim(dp.setting("feedbackCategory"));
sgCats = sgApp.content.termsOf(sgPost.id, "category");
sgIsReview = false;
for (sgCat in sgCats) if (sgCat.slug eq sgFeedback) sgIsReview = true;
sgSectionId = val(dp.setting(sgIsReview ? "testimonialsPage" : "blogPage"));
sgSection = sgSectionId ? sgApp.content.getPost(sgSectionId) : javacast("null", "");
sgTrail = [];
if (!isNull(variables.sgSection)) arrayAppend(sgTrail, { name: dp.title(sgSection), url: dp.permalink(sgSection) });
else if (arrayLen(sgCats)) arrayAppend(sgTrail, { name: dp.e(sgCats[1].name), url: sgApp.router.termUrl(sgCats[1]) });
arrayAppend(sgTrail, { name: dp.title(), url: "" });
</cfscript>
<cfif sgIsReview>
<cfscript>
sgMore = [];
sgTerm = sgApp.content.getTerm("category", sgFeedback);
if (!isNull(variables.sgTerm)) sgMore = arrayFilter(sgApp.content.listPosts({ type: "post", termId: sgTerm.id, perPage: 4 }).items, function(x) { return x.id neq sgPost.id; });
if (arrayLen(sgMore) gt 3) arrayDeleteAt(sgMore, 4);
</cfscript>
<cfoutput>
<article aria-labelledby="page-title">
  #dp.partial("page-head", { title: dp.title(), eyebrow: "Client review", trail: sgTrail })#
  <div class="page-body"><div class="container">
    <figure class="testimonial-full">
      <svg class="client-quote__mark" viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M6 17h3l2-4V7H5v6h3zm8 0h3l2-4V7h-6v6h3z"/></svg>
      <blockquote class="entry">#dp.content()#</blockquote>
      <figcaption><cite>#dp.title()#</cite></figcaption>
    </figure>
  </div></div>
  <cfif arrayLen(sgMore)>
  <section class="section section--alt" aria-labelledby="more-reviews">
    <div class="container">
      <header class="section-head"><h2 id="more-reviews">More Client Reviews</h2></header>
      <div class="quote-grid"><cfloop array="#sgMore#" item="sgItem">#dp.partial("quote-card", { post: sgItem, words: 50, link: true })#</cfloop></div>
      <cfif not isNull(variables.sgSection)><p class="section-more"><a class="btn btn--dark" href="#dp.permalink(sgSection)#">All client reviews</a></p></cfif>
    </div>
  </section>
  </cfif>
</article>
</cfoutput>
<cfelse>
<cfscript>
sgRelated = arrayFilter(dp.related(sgPost, 6), function(x) {
    for (var t in sgApp.content.termsOf(x.id, "category")) if (t.slug eq sgFeedback) return false;
    return true;
});
if (arrayLen(sgRelated) gt 3) sgRelated = arraySlice(sgRelated, 1, 3);
sgMeta = '<time datetime="' & dp.isoDate() & '">' & dp.date() & '</time>' & (dp.readingTime() ? ' · ' & dp.readingTime() & ' min read' : '');
</cfscript>
<cfoutput>
<article aria-labelledby="page-title">
  #dp.partial("page-head", { title: dp.title(), eyebrow: arrayLen(sgCats) ? sgCats[1].name : "Article", trail: sgTrail, class: "article-head" })#
  <p class="article-meta">#sgMeta#</p>
  <div class="container article-body">
    <cfif dp.hasFeaturedImage()><figure class="article-cover">#dp.featuredImage(sgPost, { sizes: "(max-width: 860px) 100vw, 800px", eager: true })#</figure></cfif>
    <div class="entry">#dp.content()#</div>
    <footer class="article-footer">
      <cfif arrayLen(sgCats)><span>Filed under <cfloop from="1" to="#arrayLen(sgCats)#" index="sgI"><a href="#dp.attr(sgApp.router.termUrl(sgCats[sgI]))#">#dp.e(sgCats[sgI].name)#</a><cfif sgI lt arrayLen(sgCats)>, </cfif></cfloop></span></cfif>
      <cfif not isNull(variables.sgSection)><a href="#dp.permalink(sgSection)#">All articles</a></cfif>
    </footer>
  </div>
  <cfif arrayLen(sgRelated)>
  <section class="section section--alt" aria-labelledby="related-title">
    <div class="container">
      <header class="section-head"><h2 id="related-title">Keep Reading</h2></header>
      <div class="post-grid"><cfloop array="#sgRelated#" item="sgItem">#dp.partial("post-card", { post: sgItem, kind: "article" })#</cfloop></div>
    </div>
  </section>
  </cfif>
</article>
</cfoutput>
</cfif>
