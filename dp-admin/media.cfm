<cfinclude template="_boot.cfm">
<cfscript>
ui.require("media");
pageTitle = "Media";
nav = "media";
writable = app.media.isWritable();
tags = app.media.allTags();
aiReady = app.llm.isConfigured();
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<cfif not writable>#ui.notice(ui.e(app.media.notWritableHelp()), "bad")#</cfif>
<div class="media-page" data-media-library data-ai="#aiReady ? 1 : 0#">
  <div class="toolbar">
    <input type="search" placeholder="Search words, alt text and tags" aria-label="Search" data-media-search>
    <select data-media-tag aria-label="Tag"><option value="">All tags</option><cfloop array="#tags#" item="t"><option value="#ui.attr(t.tag)#">#ui.e(t.tag)# (#t.count#)</option></cfloop></select>
    <a class="btn" href="media-seo.cfm">Image SEO</a>
    <label class="btn primary">Upload<input type="file" multiple accept="image/jpeg,image/png,image/webp,image/gif,image/svg+xml,.svg,application/pdf" hidden data-media-upload></label>
  </div>
  <div class="dropzone" data-dropzone>
    <p><strong>Drop images here</strong> or use Upload. They are converted to WebP in every size pages need, without their camera data.<cfif aiReady> The AI describes and tags each one.</cfif></p>
    <p class="muted small" data-upload-status aria-live="polite"></p>
  </div>
  <div class="media-wrap">
    <div class="media-grid" data-media-grid></div>
    <aside class="media-detail panel" data-media-detail hidden>
      <div class="detail-preview" data-detail-preview></div>
      <p class="muted small" data-detail-info></p>
      <div class="stack">
        #ui.field("Title", '<input data-f="title">')#
        #ui.field("Alternative text", '<textarea data-f="alt" rows="2"></textarea>', "What the image shows, for people who can't see it. Required for accessibility and search.")#
        #ui.field("Caption", '<textarea data-f="caption" rows="2"></textarea>')#
        #ui.field("Description", '<textarea data-f="description" rows="3"></textarea>')#
        #ui.field("Tags", '<input data-f="tags" placeholder="comma separated">', "Used to find images, and by the AI writer to choose them.")#
        <div class="row wrap">
          <button class="btn primary small" type="button" data-detail-save>Save</button>
          <cfif aiReady><button class="btn small" type="button" data-detail-describe>Describe with AI</button></cfif>
          <button class="btn small ghost" type="button" data-detail-copy>Copy address</button>
          <button class="btn small ghost danger" type="button" data-detail-delete>Delete</button>
        </div>
      </div>
    </aside>
  </div>
  <div class="pager" data-media-pager></div>
</div>
</cfoutput>
<cfinclude template="_footer.cfm">
