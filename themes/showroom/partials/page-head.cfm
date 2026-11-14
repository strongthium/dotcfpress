<!--- Title band: breadcrumbs, a label, the H1 and an introduction. args: title (escaped), eyebrow, intro (plain text), trail, class. --->
<cfoutput>
<header class="page-head#len(args.class ?: '') ? ' ' & dp.attr(args.class) : ''#">
  <div class="container">
    #dp.partial("crumbs", { trail: args.trail ?: "" })#
    <cfif len(trim(args.eyebrow ?: ""))><span class="eyebrow">#dp.e(args.eyebrow)#</span></cfif>
    <h1 id="page-title">#args.title#</h1>
    <cfif len(trim(args.intro ?: ""))><p>#dp.e(args.intro)#</p></cfif>
  </div>
</header>
</cfoutput>
