<cfoutput>
    </div>
  </div>
</div>
<dialog class="picker" id="media-picker" aria-label="Choose an image">
  <form method="dialog" class="picker-inner">
    <header><h2>Choose an image</h2><input type="search" placeholder="Search by words or tags" data-picker-search aria-label="Search"><button class="btn small ghost" value="cancel">Close</button></header>
    <div class="picker-upload"><label class="btn small">Upload<input type="file" accept="image/*" multiple hidden data-picker-upload></label><label class="switch unused-switch" title="Only images no page, post or setting uses yet"><input type="checkbox" data-unused><span class="track"></span>Not used yet</label><span data-picker-status></span></div>
    <div class="picker-grid" data-picker-grid></div>
  </form>
</dialog>
<dialog class="picker upload-dialog" id="upload-dialog" aria-labelledby="upload-dialog-title">
  <form method="dialog" class="picker-inner">
    <header><h2 id="upload-dialog-title">Upload</h2></header>
    <p class="muted small">Name each file as it should appear in its address (search engines read it). If the name is taken, a number is added to keep it unique. "Copy details from" gives the new file another image's title, alternative text, caption, description and tags, and writes them into the file.</p>
    <div class="up-all" data-up-all hidden><span>Same details for every file:</span> <button type="button" class="btn small" data-up-from-all>Copy details from…</button></div>
    <div class="up-rows" data-up-rows></div>
    <section class="up-choose" data-up-choose hidden>
      <div class="row"><strong data-up-choose-title>Copy details from</strong><input type="search" placeholder="Search by words or tags" aria-label="Search images" data-up-search><label class="switch unused-switch" title="Only images no page, post or setting uses yet"><input type="checkbox" data-unused><span class="track"></span>Not used yet</label><button type="button" class="btn small ghost" data-up-choose-close>Back</button></div>
      <div class="picker-grid" data-up-grid></div>
    </section>
    <footer class="row"><button class="btn primary" value="ok" data-up-ok>Upload</button><button class="btn ghost" value="cancel" formnovalidate>Cancel</button></footer>
  </form>
</dialog>
<div class="toasts" aria-live="polite"></div>
</body>
</html>
</cfoutput>
