<cfset mp = args.post>
<cfset who = dp.author(mp)>
<cfoutput>
<p class="meta">
  <cfif not (args.compact ?: false) and not structIsEmpty(who)><a class="meta-author" href="#who.url#">#who.name#</a><span aria-hidden="true"> · </span></cfif>
  <time datetime="#dp.isoDate(mp)#">#dp.date(mp)#</time>
  <cfif dp.setting("showReadingTime") and dp.readingTime(mp) gt 0>
    <span aria-hidden="true"> · </span><span>#dp.readingTime(mp)# min read</span>
    <cfif len(dp.readingLevel(mp)) and not (args.compact ?: false)><span aria-hidden="true"> · </span><span class="level level-#lCase(dp.readingLevel(mp))#">#dp.readingLevel(mp)#</span></cfif>
  </cfif>
</p>
</cfoutput>
