<cfset recent = dp.app().content.listPosts({ type: "post", perPage: 3 }).items>
<cfoutput>
<section class="not-found wrap narrow">
  <p class="big-code" aria-hidden="true">404</p>
  <h1>This page isn't here</h1>
  <p class="lede">It may have moved, or the address may be mistyped. Try a search, or start from the <a href="/">home page</a>.</p>
  #dp.searchForm()#
</section>
<cfif arrayLen(recent)>
  <section class="related wrap" aria-labelledby="recent-title">
    <h2 id="recent-title">Recent posts</h2>
    <div class="post-grid"><cfloop array="#recent#" item="r">#dp.partial("post-card", { post: r })#</cfloop></div>
  </section>
</cfif>
</cfoutput>
