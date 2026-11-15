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
    <label class="switch unused-switch" title="Only images no page, post or setting uses yet"><input type="checkbox" data-unused><span class="track"></span>Not used yet</label>
    <div class="view-toggle" role="group" aria-label="View">
      <button type="button" data-view="tiles" aria-pressed="true" title="Tiles"><svg class="ico" viewBox="0 0 24 24" aria-hidden="true"><rect x="3.5" y="3.5" width="7" height="7" rx="1"/><rect x="13.5" y="3.5" width="7" height="7" rx="1"/><rect x="3.5" y="13.5" width="7" height="7" rx="1"/><rect x="13.5" y="13.5" width="7" height="7" rx="1"/></svg><span class="visually-hidden">Tiles</span></button>
      <button type="button" data-view="details" aria-pressed="false" title="Details"><svg class="ico" viewBox="0 0 24 24" aria-hidden="true"><rect x="3.5" y="4" width="5" height="5" rx="1"/><rect x="3.5" y="15" width="5" height="5" rx="1"/><path d="M11.5 5.5h9M11.5 8h6M11.5 16.5h9M11.5 19h6"/></svg><span class="visually-hidden">Details</span></button>
    </div>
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
      <button type="button" class="btn small ghost detail-uses" data-detail-uses hidden></button>
      <div class="stack">
        #ui.field("File name", '<span class="up-name"><input data-f-name spellcheck="false" autocomplete="off" aria-describedby="name-help"><span class="muted small" data-name-ext></span></span>', '<span id="name-help">The name in its address. Renaming updates every page, post and setting that shows it, and the old addresses redirect to the new ones. A taken name gets a number added.</span>')#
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
<dialog class="picker usage-dialog" id="usage-dialog" aria-labelledby="usage-title">
  <div class="picker-inner">
    <header><h2 id="usage-title">Where it is used</h2><button type="button" class="btn small ghost" data-usage-close>Close</button></header>
    <div class="usage-head" data-usage-head></div>
    <div class="usage-body" data-usage-body aria-live="polite"></div>
  </div>
</dialog>
</cfoutput>
<cfinclude template="_footer.cfm">
