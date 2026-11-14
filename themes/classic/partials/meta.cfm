<cfset mp = args.post>
<cfoutput>
<cfif dp.setting("showMeta")>
<p class="meta">
  <time datetime="#dp.isoDate(mp)#">#dp.date(mp)#</time>
  <cfif dp.readingTime(mp) gt 0><span aria-hidden="true">/</span><span>#dp.readingTime(mp)# min read</span></cfif>
  <cfif not (args.compact ?: false)><cfset who = dp.author(mp)><cfif not structIsEmpty(who)><span aria-hidden="true">/</span><a href="#who.url#">#who.name#</a></cfif></cfif>
</p>
</cfif>
</cfoutput>
