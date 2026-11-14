<!--- A project's title, text and details: args.post, args.heading (h1 or h2), args.content (true: its text too). --->
<cfset pj = args.post>
<cfset details = dp.fields(pj)>
<cfset cats = dp.terms("portfolio-category", pj)>
<cfset sub = dp.meta("subtitle", pj)>
<cfoutput>
<div class="project-info">
  <cfif arrayLen(cats) and dp.setting("portfolioShowCategories") neq false><p class="eyebrow"><cfloop array="#cats#" item="c"><a href="#c.url#">#c.name#</a> </cfloop></p></cfif>
  <h1 class="project-title-main">#dp.title(pj)#</h1>
  <cfif len(sub)><p class="project-subtitle">#dp.e(sub)#</p></cfif>
  <cfif args.content ?: true><div class="entry-content project-text">#dp.content(pj)#</div></cfif>
  <cfif arrayLen(details)>
    <dl class="project-details">
      <cfloop array="#details#" item="d"><div><dt>#d.label#</dt><dd>#d.value#</dd></div></cfloop>
    </dl>
  </cfif>
  <cfif dp.setting("showShare")>#dp.share(pj)#</cfif>
</div>
</cfoutput>
