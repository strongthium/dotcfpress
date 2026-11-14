<!--- Service and town pages: the photo header (featured image, title, summary), then the page's layout. --->
<cfset phPost = dp.post()>
<cfoutput>
#dp.partial("hero", { title: dp.title(), eyebrow: dp.setting("heroEyebrow"), lede: phPost.excerpt, mediaId: phPost.featured_media_id })#
<div class="entry-builder">#dp.content()#</div>
</cfoutput>
