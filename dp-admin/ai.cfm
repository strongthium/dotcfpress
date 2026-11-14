<cfinclude template="_boot.cfm">
<cfsetting requesttimeout="900">
<cfscript>
ui.require("posts");
pageTitle = "AI writer";
nav = "ai";
ready = app.llm.isConfigured();
result = {};
errors = [];
if (cgi.request_method == "POST" && ready) {
    try {
        result = app.ai.draftFromSources({ topic: form.topic ?: "", urls: form.urls ?: "", notes: form.notes ?: "", tone: form.tone ?: "", words: form.words ?: 1200 }, me.id);
    } catch (any e) {
        arrayAppend(errors, e.message & (len(e.detail ?: "") ? " " & e.detail : ""));
    }
}
catalogSize = arrayLen(app.media.catalog(80));
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<cfif not ready>
  #ui.notice("Connect a model in <a href='settings.cfm?tab=ai'>Settings, AI</a> to use the writer.", "info")#
</cfif>
<cfloop array="#errors#" item="err">#ui.notice(ui.e(err), "bad")#</cfloop>
<cfif not structIsEmpty(result)>
  <section class="panel">
    <h2>Draft ready: #ui.e(result.title)#</h2>
    <p><a class="btn primary" href="edit.cfm?id=#result.id#">Open the draft</a></p>
    <cfif len(result.notes)><h3>Check before publishing</h3><p class="pre">#ui.e(result.notes)#</p></cfif>
    <cfif arrayLen(result.sources)>
      <h3>References read</h3>
      <ul class="list"><cfloop array="#result.sources#" item="s">
        <li><a href="#ui.attr(s.url)#" target="_blank" rel="noopener nofollow">#ui.e(len(s.title) ? s.title : s.url)#</a>
          <cfif not s.ok><span class="badge badge-trash">#ui.e(len(s.error) ? s.error : "no readable text")#</span><cfelseif s.trimmed><span class="muted small">(long: the first part was used)</span></cfif></li>
      </cfloop></ul>
    </cfif>
  </section>
</cfif>
<form method="post" class="panel stack" data-busy-form>
  #ui.csrfField()#
  <p class="muted">Give a topic, pages that already cover it (a competitor's, say), or both. The writer studies what they offer and what they miss, then writes an original article: it doesn't copy them or link them. It chooses pictures from your media library by their tags (#catalogSize# described images available), and saves everything as a <strong>draft</strong> for you to check.</p>
  #ui.field("Topic", ui.input("topic", form.topic ?: "", { placeholder: "How to choose a road bike for commuting" }), "", "f-topic")#
  #ui.field("Reference pages", ui.textarea("urls", form.urls ?: "", { rows: 4, placeholder: "https://example.com/an-article" & chr(10) & "https://another.example/guide" }), "One address per line, up to five.", "f-urls")#
  <div class="grid-2">
    #ui.field("Tone", ui.input("tone", form.tone ?: "", { placeholder: "clear, friendly and expert" }), "", "f-tone")#
    #ui.field("Length", ui.select("words", [{ value: 600, label: "Short (about 600 words)" }, { value: 1200, label: "Standard (about 1,200)" }, { value: 2000, label: "Long (about 2,000)" }, { value: 3000, label: "In depth (about 3,000)" }], form.words ?: 1200), "", "f-words")#
  </div>
  #ui.field("Notes for the writer", ui.textarea("notes", form.notes ?: "", { rows: 3, placeholder: "Audience, points to include, products to mention, a call to action…" }), "", "f-notes")#
  <button class="btn primary" type="submit"<cfif not ready> disabled</cfif>>Write the draft</button>
  <p class="muted small" data-busy-text hidden>Writing… this can take a minute or two.</p>
</form>
</cfoutput>
<cfinclude template="_footer.cfm">
