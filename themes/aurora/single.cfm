<cfset entry = dp.post()>
<cfset near = dp.adjacent()>
<cfoutput>
<article class="entry">
  <header class="entry-header wrap narrow">
    #dp.breadcrumbs()#
    <cfset cats = dp.categories()>
    <cfif arrayLen(cats)><p class="eyebrow"><cfloop array="#cats#" item="c"><a href="#c.url#">#c.name#</a> </cfloop></p></cfif>
    <h1 class="entry-title">#dp.title()#</h1>
    #dp.partial("meta", { post: entry })#
  </header>
  <cfif dp.hasFeaturedImage()>
    <div class="entry-image wrap">#dp.featuredImage(entry, { eager: true, sizes: "(min-width: 75rem) 72rem, 100vw" })#</div>
  </cfif>
  <div class="entry-content wrap narrow">
    #dp.hook("before_content", { post: entry })#
    #dp.content()#
    #dp.hook("after_content", { post: entry })#
  </div>
  <footer class="entry-footer wrap narrow">
    <cfset tagList = dp.tags()>
    <cfif arrayLen(tagList)><ul class="tag-list" aria-label="Tags"><cfloop array="#tagList#" item="t"><li><a href="#t.url#" rel="tag">###t.name#</a></li></cfloop></ul></cfif>
    <cfif dp.setting("showShare")>#dp.share()#</cfif>
    <cfset who = dp.author()>
    <cfif dp.setting("showAuthorBox") and not structIsEmpty(who)>
      <aside class="author-box"><p class="author-name">Written by <a href="#who.url#">#who.name#</a></p><cfif len(who.bio)><p>#who.bio#</p></cfif></aside>
    </cfif>
    <cfif not structIsEmpty(near.prev) or not structIsEmpty(near.next)>
      <nav class="post-nav" aria-label="More posts">
        <cfif not structIsEmpty(near.prev)><a class="prev" rel="prev" href="#near.prev.url#"><span>Older</span>#near.prev.title#</a></cfif>
        <cfif not structIsEmpty(near.next)><a class="next" rel="next" href="#near.next.url#"><span>Newer</span>#near.next.title#</a></cfif>
      </nav>
    </cfif>
  </footer>
</article>
<cfif dp.setting("showRelated")>
  <cfset more = dp.related(entry, 3)>
  <cfif arrayLen(more)>
    <section class="related wrap" aria-labelledby="related-title">
      <h2 id="related-title">Keep reading</h2>
      <div class="post-grid"><cfloop array="#more#" item="r">#dp.partial("post-card", { post: r })#</cfloop></div>
    </section>
  </cfif>
</cfif>
</cfoutput>
