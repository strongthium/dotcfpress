<!--- Tags, share links and the previous and next posts, under a post. --->
<cfset entry = args.post>
<cfset near = dp.adjacent()>
<cfset tagList = dp.tags()>
<cfoutput>
<footer class="entry-footer">
  <cfif arrayLen(tagList) or dp.setting("showShare")>
    <div class="entry-footer-row">
      <cfif arrayLen(tagList)><ul class="tag-list" aria-label="Tags"><cfloop array="#tagList#" item="t"><li><a href="#t.url#" rel="tag">#t.name#</a></li></cfloop></ul></cfif>
      <cfif dp.setting("showShare")>#dp.share()#</cfif>
    </div>
  </cfif>
  <cfif not structIsEmpty(near.prev) or not structIsEmpty(near.next)>
    <nav class="post-nav" aria-label="More posts">
      <cfif not structIsEmpty(near.prev)><a class="prev" rel="prev" href="#near.prev.url#"><span>Previous</span>#near.prev.title#</a><cfelse><span></span></cfif>
      <cfif not structIsEmpty(near.next)><a class="next" rel="next" href="#near.next.url#"><span>Next</span>#near.next.title#</a></cfif>
    </nav>
  </cfif>
</footer>
</cfoutput>
