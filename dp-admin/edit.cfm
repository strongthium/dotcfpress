<cfinclude template="_boot.cfm">
<cfscript>
id = val(url.id ?: (form.id ?: 0));
post = id > 0 ? app.content.getPost(id) : javacast("null", "");
if (id > 0 && isNull(variables.post)) ui.redirect("posts.cfm", "That item no longer exists.", "bad");
type = isNull(variables.post) ? (app.types.exists(url.type ?: "post") ? lCase(url.type ?: "post") : "post") : post.type;
typeInfo = app.types.get(type);
supports = function(feature) { return app.types.supports(type, feature); };
ui.require(type == "page" ? "pages" : "posts");
if (!isNull(variables.post) && !ui.can("pages") && post.author_id != me.id) ui.require("pages");
errors = [];
// The fields a type's panels send (meta_<key>); everything else in the item's meta is kept as it was.
metaKeys = "format,quoteAuthor,linkUrl,videoUrl,gallery,fields,layout,subtitle,role,company,rating,service,backTo";

if (cgi.request_method == "POST") {
    input = {
        id: id, type: type, title: form.title ?: "", slug: form.slug ?: "", content: form.content ?: "", excerpt: form.excerpt ?: "",
        status: form.status ?: "draft", published_at: replace(form.published_at ?: "", "T", " "),
        featured_media_id: val(form.featured_media_id ?: 0), seo_title: form.seo_title ?: "", seo_description: form.seo_description ?: "",
        focus_keyword: form.focus_keyword ?: "", canonical: trim(form.canonical ?: ""), noindex: (form.noindex ?: "false") == "true" ? 1 : 0
    };
    // The page builder's layout makes the content; the classic editor clears it.
    input.blocks = supports("builder") && (form.editor ?: "classic") == "builder" ? (form.blocks ?: "") : "";
    input.terms = {};
    for (tax in typeInfo.taxonomies) input.terms[tax] = form["tax_" & tax] ?: "";
    if (supports("parent")) input.parent_id = val(form.parent_id ?: 0);
    if (supports("order")) input.menu_order = val(form.menu_order ?: 0);
    if (supports("template")) input.template = form.template ?: "";
    meta = isNull(variables.post) ? {} : app.content.meta(post);
    for (k in listToArray(metaKeys)) {
        if (!structKeyExists(form, "meta_" & k)) continue;
        v = form["meta_" & k];
        if (k == "gallery") v = arrayMap(arrayFilter(listToArray(v), function(x) { return val(x) > 0; }), function(x) { return val(x); });
        else if (k == "fields") {
            v = app.util.fromJson(v, []);
            v = isArray(v) ? arrayMap(arrayFilter(v, function(f) { return isStruct(f) && len(trim((f.label ?: "") & (f.value ?: ""))); }), function(f) { return { "label": left(trim(f.label ?: ""), 120), "value": left(trim(f.value ?: ""), 2000), "url": left(trim(f.url ?: ""), 500) }; }) : [];
        }
        else if (k == "rating") v = min(5, max(0, val(v)));
        else if (k == "backTo") v = val(v);
        // Service: the pages ticked (a hidden empty field comes first, so none ticked clears it).
        else if (k == "service") v = arrayMap(arrayFilter(listToArray(v), function(x) { return val(x) > 0; }), function(x) { return int(val(x)); });
        else v = trim(v);
        meta[k] = v;
    }
    input.meta = meta;
    if (len(input.canonical) && !reFindNoCase("^https?://", input.canonical)) arrayAppend(errors, "The canonical address must start with https://");
    if (!arrayLen(errors)) {
        try {
            savedId = app.content.save(input, me.id);
            ui.redirect("edit.cfm?id=#savedId#", input.status == "published" ? "Saved and published." : "Saved.");
        } catch (any e) {
            arrayAppend(errors, e.message);
        }
    }
    post = duplicate(input);
    post.meta = serializeJSON(meta);
    structAppend(post, { id: id, word_count: 0, reading_minutes: 0, reading_level: "", reading_grade: "", analysis: "", author_id: me.id, parent_id: val(form.parent_id ?: 0), menu_order: val(form.menu_order ?: 0), template: form.template ?: "", updated_at: "", created_at: "" }, false);
}
if (isNull(variables.post)) {
    post = { id: 0, type: type, title: "", slug: "", content: "", excerpt: "", status: "draft", published_at: "", featured_media_id: 0,
             seo_title: "", seo_description: "", focus_keyword: "", canonical: "", noindex: 0, parent_id: 0, menu_order: 0, template: "", blocks: "", meta: "",
             word_count: 0, reading_minutes: 0, reading_level: "", reading_grade: "", analysis: "", author_id: me.id, updated_at: "", created_at: "" };
}
meta = app.content.meta(post);
singular = typeInfo.singular;
pageTitle = (post.id ? "Edit " : "New ") & lCase(singular);
nav = type == "page" ? "pages" : (type == "post" ? "posts" : "type-" & type);
analysis = app.util.fromJson(post.analysis ?: "", {});
theme = app.themes.info(app.themes.active());
parents = supports("parent") ? app.content.listPosts({ type: type, status: "any", perPage: 500 }).items : [];
pubValue = len(post.published_at) ? dateTimeFormat(app.util.parseDbDate(post.published_at), "yyyy-mm-dd'T'HH:nn") : "";
viewUrl = typeInfo.public && post.id && post.status == "published" ? app.router.postUrl(post) : "";
// New items start in the page builder when the type has it; existing ones open in the editor they were written in.
editorMode = supports("builder") && (len(post.blocks ?: "") || (!post.id && !len(post.content))) ? "builder" : "classic";
builderConfig = app.util.js({
    forms: arrayMap(app.forms.list(), function(fm) { return { slug: fm.slug, title: fm.title }; }),
    categories: arrayMap(app.content.listTerms("category"), function(c) { return { slug: c.slug, name: c.name }; }),
    portfolioCategories: arrayMap(app.content.termTree("portfolio-category"), function(c) { return { slug: c.slug, name: repeatString("— ", c.depth) & c.name }; }),
    testimonialCategories: arrayMap(app.content.listTerms("testimonial-category"), function(c) { return { slug: c.slug, name: c.name }; }),
    services: arrayMap(app.content.listPosts({ type: "page", status: "published", perPage: 500, order: "p.title" }).items, function(p) { return { id: p.id, title: p.title }; }),
    pages: arrayMap(app.content.listPosts({ type: "public", perPage: 400, order: "p.type, p.title" }).items, function(p) { return { title: p.title, url: app.router.postPath(p) }; })
});
extraHead = '<link rel="stylesheet" href="#app.asset("core/assets/blocks.css")#"><link rel="stylesheet" href="#app.asset("dp-admin/assets/builder.css")#"><script src="#app.asset("dp-admin/assets/builder.js")#" defer></script>';
if (type == "page") basePath = "/";
else if (type == "post") basePath = reReplace(app.router.postPath({ type: "post", slug: "SLUG", id: post.id, published_at: post.published_at, created_at: post.created_at }), "SLUG/?$", "");
else basePath = "/" & (len(typeInfo.base) ? typeInfo.base & "/" : "");
// Layouts the active theme offers for this type (theme.json "layouts": {"portfolio": [...]}).
layoutOptions = [{ value: "", label: "The theme's default" }];
if (isStruct(theme.layouts ?: "") && isArray(theme.layouts[type] ?: "")) for (lo in theme.layouts[type]) arrayAppend(layoutOptions, { value: lo.value, label: lo.label });
format = meta.format ?: "standard";
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<cfloop array="#errors#" item="err">#ui.notice(ui.e(err), "bad")#</cfloop>
<form method="post" class="editor-form" data-editor-form data-post-id="#post.id#" data-type="#type#">
  #ui.csrfField()#
  <input type="hidden" name="id" value="#post.id#">
  <input type="hidden" name="editor" value="#editorMode#" data-editor-mode>
  <textarea name="blocks" hidden data-blocks>#ui.e(len(post.blocks ?: "") ? app.blocks.forEditor(post.blocks) : "")#</textarea>
  <script type="application/json" data-builder-config>#builderConfig#</script>
  <div class="editor-layout">
    <div class="editor-main">
      <input class="title-input" name="title" value="#ui.attr(post.title)#" placeholder="#supports('testimonial') ? 'Name of the person' : 'Title'#" aria-label="#supports('testimonial') ? 'Name' : 'Title'#" data-title>
      <cfif typeInfo.public>
        <div class="slug-row muted small">#ui.e(app.siteUrl())##ui.e(app.router.link(basePath))#<input name="slug" value="#ui.attr(post.slug)#" aria-label="Address" data-slug size="30">/ <cfif len(viewUrl)><a href="#ui.attr(viewUrl)#" target="_blank" rel="noopener">View</a></cfif></div>
      <cfelse>
        <input type="hidden" name="slug" value="#ui.attr(post.slug)#" data-slug>
      </cfif>

      <cfif supports("builder")>
        <div class="row editor-mode-row">
          <div class="editor-switch" role="group" aria-label="Editor"><button type="button" data-editor-switch="builder" aria-pressed="#editorMode eq 'builder' ? 'true' : 'false'#">Page builder</button><button type="button" data-editor-switch="classic" aria-pressed="#editorMode eq 'classic' ? 'true' : 'false'#">Classic</button></div>
        </div>
        <div class="dpb-editor" data-builder#editorMode eq "builder" ? "" : " hidden"#></div>
      </cfif>

      <cfif supports("testimonial")><h2 class="editor-label">What they said</h2></cfif>
      <div class="rte" data-rte#editorMode eq "builder" ? " hidden" : ""#>
        <div class="rte-toolbar" role="toolbar" aria-label="Formatting">
          <select data-block aria-label="Block"><option value="p">Paragraph</option><option value="h2">Heading 2</option><option value="h3">Heading 3</option><option value="h4">Heading 4</option><option value="blockquote">Quote</option><option value="pre">Code</option></select>
          <button type="button" data-cmd="bold" title="Bold (Ctrl+B)"><b>B</b></button>
          <button type="button" data-cmd="italic" title="Italic (Ctrl+I)"><i>I</i></button>
          <button type="button" data-cmd="insertUnorderedList" title="Bulleted list">• List</button>
          <button type="button" data-cmd="insertOrderedList" title="Numbered list">1. List</button>
          <button type="button" data-cmd="createLink" title="Link (Ctrl+K)">Link</button>
          <button type="button" data-cmd="unlink" title="Remove link">Unlink</button>
          <button type="button" data-insert-image title="Insert an image from the library">Image</button>
          <select data-shortcode aria-label="Insert"><option value="">Insert…</option><option value="[toc]">Table of contents</option><option value='[button url="/contact/"]Get in touch[/button]'>Button</option><option value='[youtube id=""]'>YouTube video</option><option value='[gallery ids="" columns="3"]'>Gallery</option><option value='[posts count="3"]'>Latest posts</option><option value='[portfolio columns="3" count="9" filter="yes"]'>Portfolio</option><option value='[testimonials count="6" layout="slider"]'>Testimonials</option><cfloop array="#app.forms.list()#" item="fm"><option value='[form slug="#ui.attr(fm.slug)#"]'>Form: #ui.e(fm.title)#</option></cfloop></select>
          <button type="button" data-source title="Edit the HTML">HTML</button>
        </div>
        <div class="rte-area entry-content" contenteditable="true" data-rte-area aria-label="Content" role="textbox" aria-multiline="true"></div>
        <textarea name="content" class="rte-source" data-rte-source spellcheck="false" aria-label="HTML">#ui.e(post.content)#</textarea>
      </div>

      <cfif supports("gallery") or supports("formats")>
        <section class="panel" data-show-format="#supports('gallery') ? '' : 'gallery'#"<cfif not supports("gallery") and format neq "gallery"> hidden</cfif>>
          <div class="panel-head"><h2>Gallery</h2><span class="muted small">Drag to reorder. The first image leads.</span></div>
          <div class="gallery-field" data-gallery-field>
            <input type="hidden" name="meta_gallery" value="#arrayToList(meta.gallery ?: [])#">
            <div class="gallery-thumbs" data-gallery-thumbs><cfloop array="#meta.gallery ?: []#" item="gid"><cfset gm = app.media.get(val(gid))><cfif not isNull(variables.gm)><figure class="gallery-thumb" draggable="true" data-id="#gm.id#"><img src="#ui.attr(app.media.fileUrl(gm, 320))#" alt=""><button type="button" data-remove title="Remove">×</button></figure></cfif></cfloop></div>
            <button class="btn small" type="button" data-gallery-add>Add images</button>
          </div>
        </section>
      </cfif>

      <cfif supports("fields")>
        <section class="panel">
          <div class="panel-head"><h2>#ui.e(singular)# details</h2><span class="muted small">Shown beside the #lCase(singular)#: Cabinets → Painted two tone, Location → Anytown.</span></div>
          <div class="fields-field" data-fields-field>
            <input type="hidden" name="meta_fields" value="#ui.attr(serializeJSON(meta.fields ?: []))#">
            <div data-fields-rows></div>
            <button class="btn small" type="button" data-fields-add>Add a detail</button>
          </div>
        </section>
      </cfif>

      <cfif supports("excerpt")>
        <details class="panel" #len(post.excerpt) ? "open" : ""#>
          <summary>Excerpt</summary>
          #ui.textarea("excerpt", post.excerpt, { rows: 3, placeholder: "A short summary for listings and search results. Empty: the first words." })#
        </details>
      </cfif>

      <cfif supports("seo")>
        <section class="panel seo-panel" id="seo" data-seo>
          <div class="panel-head"><h2>Search and sharing</h2><span class="muted small" data-seo-score></span></div>
          <div class="snippet" aria-label="Preview in search results">
            <div class="snippet-url" data-snippet-url></div>
            <div class="snippet-title" data-snippet-title></div>
            <div class="snippet-desc" data-snippet-desc></div>
          </div>
          <div class="grid-2">
            #ui.field("Search title", ui.input("seo_title", post.seo_title, { placeholder: "Empty: the title", "data-seo-title": "" }), "<span data-count-for='f-seo_title'></span>", "f-seo_title")#
            #ui.field("Focus keyword", ui.input("focus_keyword", post.focus_keyword, { placeholder: "What people search for" }), "", "f-focus_keyword")#
          </div>
          #ui.field("Meta description", ui.textarea("seo_description", post.seo_description, { rows: 2, placeholder: "Empty: the excerpt" }), "<span data-count-for='f-seo_description'></span>", "f-seo_description")#
          <details>
            <summary>Advanced</summary>
            #ui.field("Canonical address", ui.input("canonical", post.canonical, { placeholder: "Empty: this page's own address" }), "Only when this content's main copy is elsewhere.", "f-canonical")#
            #ui.toggle("noindex", post.noindex == 1, "Hide from search engines (noindex)")#
          </details>
          <ul class="checks compact" data-seo-checks aria-live="polite"></ul>
        </section>
      </cfif>
    </div>

    <aside class="editor-side">
      <section class="panel rte-inspector-panel" data-rte-inspector hidden aria-label="Selected in the content"></section>
      <cfif supports("builder")><section class="panel dpb-inspector-panel"#editorMode eq "builder" ? "" : " hidden"# aria-label="Selected part of the page"><div data-dpb-inspector></div></section></cfif>
      <section class="panel">
        <h2>Publish</h2>
        #ui.field("Status", ui.select("status", [{ value: "draft", label: "Draft" }, { value: "published", label: "Published" }], post.status == "trash" ? "draft" : post.status), "", "f-status")#
        #ui.field("Date", ui.input("published_at", pubValue, { type: "datetime-local" }), "A future date schedules it.", "f-published_at")#
        <div class="row"><button class="btn primary" type="submit">Save</button><cfif len(viewUrl)><a class="btn ghost" href="#ui.attr(viewUrl)#" target="_blank" rel="noopener">View</a></cfif></div>
      </section>

      <cfif supports("testimonial")>
        <section class="panel">
          <h2>About them</h2>
          #ui.field("Role or place", ui.input("meta_role", meta.role ?: "", { placeholder: "Homeowner, Anytown" }), "", "f-meta_role")#
          #ui.field("Company", ui.input("meta_company", meta.company ?: "", { placeholder: "ACME Co." }), "", "f-meta_company")#
          #ui.field("Rating", ui.select("meta_rating", [{ value: 0, label: "No rating" }, { value: 5, label: "★★★★★" }, { value: 4, label: "★★★★" }, { value: 3, label: "★★★" }, { value: 2, label: "★★" }, { value: 1, label: "★" }], val(meta.rating ?: 0)), "", "f-meta_rating")#
          <cfset chosenServices = app.content.serviceIdsOf(meta.service ?: [])>
          <cfsavecontent variable="serviceChecks"><input type="hidden" name="meta_service" value=""><div class="checklist" id="f-meta_service"><cfloop array="#app.content.listPosts({ type: 'page', status: 'published', perPage: 500, order: 'p.title' }).items#" item="pg"><label><input type="checkbox" name="meta_service" value="#pg.id#"<cfif arrayFind(chosenServices, pg.id)> checked</cfif>> #ui.e(pg.title)#</label></cfloop></div></cfsavecontent>
          #ui.field("Services", serviceChecks, "The service pages this review is about. With a rating, it goes into the structured data (schema.org) as a review of each.", "")#
        </section>
      </cfif>

      <cfif supports("formats")>
        <section class="panel">
          <h2>Format</h2>
          #ui.field("Kind of post", ui.select("meta_format", [{ value: "standard", label: "Standard" }, { value: "quote", label: "Quote" }, { value: "link", label: "Link" }, { value: "video", label: "Video" }, { value: "gallery", label: "Gallery" }, { value: "audio", label: "Audio" }, { value: "aside", label: "Aside (no title)" }], format, { "data-format-select": "" }), "Themes show some formats their own way (a quote large, a video at the top).", "f-meta_format")#
          <div data-show-format="quote"<cfif format neq "quote"> hidden</cfif>>#ui.field("Quote by", ui.input("meta_quoteAuthor", meta.quoteAuthor ?: ""), "The text of the post is the quote.", "f-meta_quoteAuthor")#</div>
          <div data-show-format="link"<cfif format neq "link"> hidden</cfif>>#ui.field("Link to", ui.input("meta_linkUrl", meta.linkUrl ?: "", { placeholder: "https://" }), "", "f-meta_linkUrl")#</div>
          <div data-show-format="video,audio"<cfif not listFind("video,audio", format)> hidden</cfif>>#ui.field("Video or audio address", ui.input("meta_videoUrl", meta.videoUrl ?: "", { placeholder: "https://www.youtube.com/watch?v=…" }), "YouTube, Vimeo, or a file (.mp4, .mp3).", "f-meta_videoUrl")#</div>
        </section>
      </cfif>

      <cfif arrayLen(layoutOptions) gt 1 or supports("fields")>
        <section class="panel">
          <h2>Layout</h2>
          #ui.field("#singular# layout", ui.select("meta_layout", layoutOptions, meta.layout ?: ""), "How the theme shows this #lCase(singular)#.", "f-meta_layout")#
          <cfif supports("fields")>#ui.field("Subtitle", ui.input("meta_subtitle", meta.subtitle ?: ""), "A line under the title.", "f-meta_subtitle")#</cfif>
          <cfif supports("gallery")>
            <cfset backOpts = [{ value: 0, label: "The theme's choice" }]>
            <cfloop array="#app.content.listPosts({ type: 'page', status: 'any', perPage: 500 }).items#" item="pg"><cfset arrayAppend(backOpts, { value: pg.id, label: pg.title })></cfloop>
            #ui.field("Back to", ui.select("meta_backTo", backOpts, val(meta.backTo ?: 0)), "The page the ""back to the list"" link between projects goes to.", "f-meta_backTo")#
          </cfif>
        </section>
      </cfif>

      <cfif typeInfo.public and supports("seo")>
        <section class="panel" data-reading>
          <h2>Reading</h2>
          <p class="reading-line"><strong data-words>#post.word_count#</strong> words · <strong data-minutes>#post.reading_minutes#</strong> min · <span data-level>#ui.e(len(post.reading_level) ? post.reading_level : "–")#</span><cfif len(post.reading_grade)> · grade <span data-grade>#ui.e(post.reading_grade)#</span></cfif></p>
          <p class="muted small" data-analysis-source>#(analysis.source ?: "internal") eq "ai" ? "Analysed by the AI" : "Measured by DotCFPress"#</p>
          <cfif post.id and app.llm.isConfigured()>
            <button class="btn small" type="button" data-ai-analyze>Analyse with AI</button>
          </cfif>
          <div data-ai-result class="ai-result" #(analysis.source ?: "") eq "ai" ? "" : "hidden"#>
            <cfif (analysis.source ?: "") eq "ai" and isStruct(analysis.result ?: "")>
              <p><strong>Audience:</strong> #ui.e(analysis.result.audience ?: "")#</p>
              <p>#ui.e(analysis.result.summary ?: "")#</p>
            </cfif>
          </div>
        </section>
      </cfif>

      <cfloop array="#typeInfo.taxonomies#" item="taxKey">
        <cfset tx = app.types.taxonomy(taxKey)>
        <cfset chosen = post.id ? app.content.termsOf(post.id, taxKey) : []>
        <section class="panel">
          <h2>#ui.e(tx.label)#</h2>
          <cfif tx.hierarchical>
            <cfset chosenIds = arrayMap(chosen, function(t) { return t.id; })>
            <div class="checklist">
              <cfloop array="#app.content.termTree(taxKey)#" item="c"><label style="padding-left:#c.depth * 1.1#rem"><input type="checkbox" name="tax_#taxKey#" value="#c.id#"<cfif arrayFind(chosenIds, c.id)> checked</cfif>> #ui.e(c.name)#</label></cfloop>
            </div>
            <input name="tax_#taxKey#" placeholder="Add a new #lCase(tx.singular)#" aria-label="New #lCase(tx.singular)#">
          <cfelse>
            <div class="tag-editor" data-tag-editor data-label="Add a #lCase(tx.singular)#" data-placeholder="Add a #lCase(tx.singular)#" data-input-id="f-tax-#taxKey#" data-suggestions="#ui.attr(app.util.js(arrayMap(app.content.listTerms(taxKey), function(t) { return t.name; })))#"><input type="hidden" name="tax_#taxKey#" value="#ui.attr(arrayToList(arrayMap(chosen, function(t) { return t.name; }), ', '))#"></div>
            <p class="muted small">Enter or a comma adds one; suggestions come from the ones you already use.</p>
          </cfif>
        </section>
      </cfloop>

      <cfif supports("parent") or supports("template") or supports("order")>
        <section class="panel">
          <h2>#ui.e(singular)#</h2>
          <cfif supports("parent")>
            <cfset parentOptions = [{ value: 0, label: "(none)" }]>
            <cfloop array="#parents#" item="pg"><cfif pg.id neq post.id><cfset arrayAppend(parentOptions, { value: pg.id, label: pg.title })></cfif></cfloop>
            #ui.field("Parent", ui.select("parent_id", parentOptions, post.parent_id), "", "f-parent_id")#
          </cfif>
          <cfif supports("template")>
            <cfset tplOptions = [{ value: "", label: "Default" }]>
            <cfloop array="#theme.templates#" item="tp"><cfset arrayAppend(tplOptions, { value: tp.file, label: tp.label })></cfloop>
            #ui.field("Template", ui.select("template", tplOptions, post.template), "", "f-template")#
          </cfif>
          <cfif supports("order")>#ui.field("Order", ui.input("menu_order", post.menu_order, { type: "number", class: "short" }), "Lower numbers come first.", "f-menu_order")#</cfif>
        </section>
      </cfif>

      <cfif supports("featured")>
        <section class="panel">
          <h2>#supports("testimonial") ? "Photo" : "Featured image"#</h2>
          #ui.mediaField("featured_media_id", val(post.featured_media_id))#
          <p class="muted small">#supports("testimonial") ? "A photo of the person (optional)." : "Shown at the top, in listings and when it is shared."#</p>
        </section>
      </cfif>
    </aside>
  </div>
</form>
</cfoutput>
<cfinclude template="_footer.cfm">
