<cfoutput>
    </div>
  </div>
</div>
<dialog class="picker" id="media-picker" aria-label="Choose an image">
  <form method="dialog" class="picker-inner">
    <header><h2>Choose an image</h2><input type="search" placeholder="Search by words or tags" data-picker-search aria-label="Search"><button class="btn small ghost" value="cancel">Close</button></header>
    <div class="picker-upload"><label class="btn small">Upload<input type="file" accept="image/*" multiple hidden data-picker-upload></label><span data-picker-status></span></div>
    <div class="picker-grid" data-picker-grid></div>
  </form>
</dialog>
<div class="toasts" aria-live="polite"></div>
</body>
</html>
</cfoutput>
