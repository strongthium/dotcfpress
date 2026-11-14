<cfset recent = dp.app().content.listPosts({ type: "post", perPage: 3 }).items>
<cfoutput>
<section class="not-found wrap">
  <p class="big-code" aria-hidden="true">404</p>
  <h1>Page not found</h1>
  <p class="lede">The page may have moved, or the address may be mistyped. Search for it, or start again from the <a href="/">home page</a>.</p>
  #dp.searchForm()#
</section>
<cfif arrayLen(recent)>
  <section class="related wrap" aria-labelledby="recent-title">
    <h2 id="recent-title" class="section-title">Recent work</h2>
    <div class="projects layout-grid" style="--cols:3"><cfloop array="#recent#" item="r">#dp.partial("card", { post: r })#</cfloop></div>
  </section>
</cfif>
</cfoutput>
