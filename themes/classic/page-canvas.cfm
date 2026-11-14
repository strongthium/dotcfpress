<!--- The page builder lays out the whole page: no title band (the layout has the page's heading), full and edge sections across the window. --->
<cfoutput>
<article class="entry entry-page entry-canvas">
  <div class="entry-body wrap">
    <div class="entry-content is-full">#dp.content()#</div>
  </div>
</article>
</cfoutput>
