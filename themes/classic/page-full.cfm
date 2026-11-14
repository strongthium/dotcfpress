<cfoutput>
<article class="entry entry-page entry-full">
  #dp.partial("title-area", { title: dp.title(), post: dp.post() })#
  <div class="entry-body wrap">
    <div class="entry-content is-full">#dp.content()#</div>
  </div>
</article>
</cfoutput>
