<cfinclude template="_boot.cfm">
<cfscript>
ui.require("media");
pageTitle = "Image SEO";
nav = "media";
aiReady = app.llm.isConfigured();
saved = app.options.get("media.seo", {});
if (!isStruct(saved)) saved = {};
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<div class="stack" data-image-seo>
  <p class="muted">The AI looks at each image that needs it and fills in what is missing: <strong>tags</strong> for every object it
    identifies and for the kind of space it shows (kitchen, bathroom, basement…), then <strong>alt text</strong>, a <strong>title</strong>
    (where the title is only a file name), a <strong>caption</strong> and a <strong>description</strong> where those are empty. What a person
    wrote is kept. With "Write into the files", the same details go into each image file's own metadata (XMP), which image search,
    Windows, macOS and photo tools read.</p>
  <cfif not aiReady>#ui.notice('No AI model is connected. <a href="settings.cfm?tab=ai">Connect one in Settings, AI</a> (it needs a model that can see images).', "bad")#</cfif>

  <form class="panel stack" data-seo-form>
    <div class="grid-2">
      #ui.field("Images whose description has fewer than", ui.input("minWords", val(saved.minWords ?: 12), { type: "number", min: 1, max: 200, class: "short" }),
        "words (and every image without alt text). A shorter description is written again; a longer one is kept.", "f-minWords")#
      #ui.field("At the same time", ui.select("workers", [{ value: 1, label: "1 image" }, { value: 2, label: "2 images" }, { value: 3, label: "3 images" }], val(saved.workers ?: 2)),
        "More is faster; fewer keeps within an AI provider's rate limits.", "f-workers")#
    </div>
    <div class="field">#ui.toggle("embed", (saved.embed ?: true) == true, "Write into the files too (XMP metadata in each WebP, JPEG and PNG copy)")#</div>
    <div class="row wrap">
      <button class="btn" type="button" data-scan>Count the images</button>
      <button class="btn primary" type="submit" data-start disabled>Optimize</button>
      <button class="btn ghost" type="button" data-stop hidden>Stop</button>
      <span class="muted small" data-scan-result></span>
    </div>
  </form>

  <section class="panel" data-seo-progress hidden>
    <div class="progress"><span data-bar style="width:0"></span></div>
    <p class="small" data-status></p>
    <ul class="seo-log" data-log></ul>
  </section>
</div>
<script src="#app.asset('dp-admin/assets/media-seo.js')#" defer></script>
</cfoutput>
<cfinclude template="_footer.cfm">
