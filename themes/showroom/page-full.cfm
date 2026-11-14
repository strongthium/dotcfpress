<!--- Full width: the title band, then the page builder layout across the page. --->
<cfoutput>
<article aria-labelledby="page-title">
  #dp.partial("page-head", { title: dp.title(), intro: dp.post().excerpt })#
  <div class="entry-builder entry-builder--padded">#dp.content()#</div>
</article>
</cfoutput>
