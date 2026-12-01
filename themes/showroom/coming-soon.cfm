<!---
  Coming soon: the address of something not published yet that the site already links to (an article still being
  written). Its title only, then the newest articles and a way to get in touch. Not indexed; not kept by caches.
--->
<cfscript>
csItem = dp.ctx().upcoming;
csKinds = { post: "article", page: "page", portfolio: "project" };
csKind = csKinds[csItem.type] ?: "page";
csBlog = val(dp.setting("blogPage")) ? dp.app().content.getPost(val(dp.setting("blogPage"))) : javacast("null", "");
csLatest = dp.app().content.listPosts({ type: "post", status: "published", perPage: 3, order: "p.published_at DESC" }).items;
dp.app().content.prime(csLatest);
</cfscript>
<cfoutput>
<article aria-labelledby="page-title">
  #dp.partial("page-head", { title: dp.e(csItem.title), eyebrow: "Coming soon", intro: "We're still putting this #csKind# together. It will be here shortly, so please check back soon.", trail: [] })#
  <cfif arrayLen(csLatest)>
  <section class="section section--alt" aria-labelledby="cs-latest">
    <div class="container">
      <header class="section-head"><h2 id="cs-latest">In the Meantime, Read Our Latest Articles</h2></header>
      <div class="post-grid"><cfloop array="#csLatest#" item="csPost">#dp.partial("post-card", { post: csPost, kind: "article" })#</cfloop></div>
      <p class="section-more">
        <cfif not isNull(variables.csBlog)><a class="btn btn--dark" href="#dp.permalink(csBlog)#">All articles</a></cfif>
        <a class="btn" href="#dp.link('/contact/')#">Talk to our team</a>
      </p>
    </div>
  </section>
  </cfif>
</article>
</cfoutput>
