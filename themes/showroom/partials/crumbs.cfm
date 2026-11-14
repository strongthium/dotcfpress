<!--- Breadcrumb trail: args.trail [{name, url}] after Home (names already escaped by the caller with dp.e), else the core trail. --->
<cfif isArray(args.trail ?: "")>
<cfoutput><nav class="breadcrumbs" aria-label="Breadcrumb"><ol><li><a href="#dp.link('/')#">Home</a></li><cfloop from="1" to="#arrayLen(args.trail)#" index="crI"><cfif crI eq arrayLen(args.trail)><li><span aria-current="page">#args.trail[crI].name#</span></li><cfelse><li><a href="#dp.attr(args.trail[crI].url)#">#args.trail[crI].name#</a></li></cfif></cfloop></ol></nav></cfoutput>
<cfelse>
<cfoutput>#dp.breadcrumbs()#</cfoutput>
</cfif>
