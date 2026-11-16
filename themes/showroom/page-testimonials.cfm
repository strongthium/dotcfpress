<!---
  Testimonials: the page's own text, then every client review: the posts in the reviews category (with a link to the
  full review) and the short testimonials whose author has no review post.
--->
<cfscript>
tsApp = dp.app();
tsReviews = [];
tsTerm = tsApp.content.getTerm("category", trim(dp.setting("feedbackCategory")));
if (!isNull(variables.tsTerm)) tsReviews = tsApp.content.listPosts({ type: "post", termId: tsTerm.id, perPage: 200 }).items;
tsNames = {};
for (tsR in tsReviews) tsNames[lCase(trim(tsR.title))] = true;
tsShort = arrayFilter(tsApp.content.listPosts({ type: "testimonial", perPage: 200 }).items, function(x) { return !structKeyExists(tsNames, lCase(trim(x.title))); });
</cfscript>
<cfoutput>
<article aria-labelledby="page-title">
  #dp.partial("page-head", { title: dp.title(), intro: dp.post().excerpt })#
  <cfif len(trim(dp.post().content))><div class="entry-builder entry-builder--padded">#dp.content()#</div></cfif>
  <section class="section section--alt" aria-label="Client reviews">
    <div class="container">
      <div class="quote-grid">
        <cfloop array="#tsReviews#" item="tsItem">#dp.partial("quote-card", { post: tsItem, words: 70, link: true })#</cfloop>
        <cfloop array="#tsShort#" item="tsItem">#dp.partial("quote-card", { post: tsItem, words: 70 })#</cfloop>
      </div>
    </div>
  </section>
</article>
</cfoutput>
