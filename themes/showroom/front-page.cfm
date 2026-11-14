<!--- The front page: the photo header (featured image, title, summary, service links), then the page's layout. --->
<cfscript>
fpPost = dp.post();
fpLinks = [];
for (fpLine in listToArray(dp.setting("homeLinks"), chr(10))) {
    if (listLen(fpLine, "|") eq 2) arrayAppend(fpLinks, { label: trim(listFirst(fpLine, "|")), url: trim(listLast(fpLine, "|")) });
}
</cfscript>
<cfoutput>
#dp.partial("hero", { title: dp.title(), eyebrow: dp.setting("homeEyebrow"), lede: fpPost.excerpt, mediaId: fpPost.featured_media_id, links: fpLinks })#
<div class="entry-builder">#dp.content()#</div>
</cfoutput>
