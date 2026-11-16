<!--- Previous project, back to the portfolio, next project. --->
<cfset near = dp.adjacent()>
<!--- A project may name its own page to go back to (Portfolio, Layout); else the theme's setting. --->
<cfset backId = val(dp.meta("backTo") ?: 0) ? val(dp.meta("backTo")) : val(dp.setting("portfolioPage"))>
<cfset back = backId ? dp.app().content.getPost(backId) : javacast("null", "")>
<cfoutput>
<nav class="project-nav wrap" aria-label="More projects">
  <cfif not structIsEmpty(near.prev)><a class="prev" rel="prev" href="#near.prev.url#"><span>Previous</span>#near.prev.title#</a><cfelse><span></span></cfif>
  <cfif not isNull(variables.back) and back.status eq "published"><a class="back" href="#dp.permalink(back)#" aria-label="Back to #dp.attr(back.title)#"><span class="back-grid" aria-hidden="true"><i></i><i></i><i></i><i></i></span></a><cfelse><span></span></cfif>
  <cfif not structIsEmpty(near.next)><a class="next" rel="next" href="#near.next.url#"><span>Next</span>#near.next.title#</a><cfelse><span></span></cfif>
</nav>
</cfoutput>
