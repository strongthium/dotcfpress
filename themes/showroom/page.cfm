<!--- A plain page (privacy, accessibility, terms): the title band, then the text at a reading width. --->
<cfoutput>
<article aria-labelledby="page-title">
  #dp.partial("page-head", { title: dp.title(), intro: dp.post().excerpt })#
  <div class="page-body"><div class="container"><div class="entry">#dp.content()#</div></div></div>
</article>
</cfoutput>
