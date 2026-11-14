<cfinclude template="_boot.cfm">
<cfscript>
pageTitle = "Dashboard";
nav = "dashboard";
postCounts = app.content.counts("post");
pageCounts = app.content.counts("page");
mediaCount = app.media.list({ perPage: 1 }).total;
forms = app.forms.list();
entryCount = 0;
for (f in forms) entryCount += f.entry_count;
drafts = app.content.listPosts({ type: "any", status: "draft", perPage: 6, order: "p.updated_at DESC" }).items;
writable = app.media.isWritable();
pretty = app.router.pretty();
aiReady = app.llm.isConfigured();
usage = app.options.get("ai.usage", {});
// Published pages that need work: a low SEO score or text that is hard to read (Settings, Writing, Dashboard).
seoTarget = val(app.options.get("content.seoTarget", 70));
maxGrade = val(app.options.get("content.maxGrade", 10));
attention = app.content.needsAttention(seoTarget, maxGrade, structKeyExists(url, "all") ? 500 : 10);
</cfscript>
<cfinclude template="_header.cfm">
<cfoutput>
<section class="cards">
  <a class="stat" href="posts.cfm?type=post"><strong>#postCounts.published#</strong><span>Published posts</span><small>#postCounts.draft# drafts · #postCounts.scheduled# scheduled</small></a>
  <a class="stat" href="posts.cfm?type=page"><strong>#pageCounts.published#</strong><span>Pages</span><small>#pageCounts.draft# drafts</small></a>
  <a class="stat" href="media.cfm"><strong>#mediaCount#</strong><span>Media items</span><small>WebP, every size</small></a>
  <a class="stat" href="forms.cfm"><strong>#entryCount#</strong><span>Form entries</span><small>#arrayLen(forms)# form#arrayLen(forms) eq 1 ? '' : 's'#</small></a>
</section>

<section class="panel attention" id="attention">
  <div class="panel-head"><h2>Needs attention</h2><span class="muted small">SEO score under #seoTarget# or reading grade over #maxGrade# · <a href="settings.cfm?tab=writing">change</a></span></div>
  <cfif attention.total>
    <table class="table attention-table">
      <thead><tr><th>Page</th><th>SEO</th><th>Reading</th><th><span class="visually-hidden">Open</span></th></tr></thead>
      <tbody>
      <cfloop array="#attention.items#" item="a">
        <tr>
          <td data-label="Page"><a class="strong" href="edit.cfm?id=#a.id#">#ui.e(a.title)#</a> <span class="muted small">#ui.e(app.types.get(a.type).singular ?: a.type)#</span></td>
          <td data-label="SEO"><span class="score #a.score lt seoTarget ? (a.score lt seoTarget * .6 ? 'bad' : 'ok') : 'good'#">#a.score#</span></td>
          <td data-label="Reading"><cfif a.grade gt 0><span class="score #a.grade gt maxGrade ? (a.grade gt maxGrade + 3 ? 'bad' : 'ok') : 'good'#">Grade #numberFormat(a.grade, "0.0")#</span> <span class="muted small">#ui.e(a.level)#</span><cfelse><span class="muted">–</span></cfif></td>
          <td class="actions"><a class="btn small" href="edit.cfm?id=#a.id##chr(35)#seo">Improve</a></td>
        </tr>
      </cfloop>
      </tbody>
    </table>
    <cfif attention.total gt arrayLen(attention.items)><p class="small"><a href="index.cfm?all=1#chr(35)#attention">All #attention.total# pages</a></p></cfif>
  <cfelse>
    <p class="muted">Every published page scores #seoTarget# or more for SEO and reads at grade #maxGrade# or below.</p>
  </cfif>
</section>

<div class="columns">
  <section class="panel">
    <h2>Site health</h2>
    <ul class="checks">
      <li class="good"><strong>Database:</strong> #ui.e(app.db.getDialect() eq "mysql" ? "MySQL / MariaDB" : "SQLite")#, the site's default database in DotCF.</li>
      <cfif writable>
        <li class="good"><strong>Uploads:</strong> the site may write <code>uploads/</code>.</li>
      <cfelse>
        <li class="bad"><strong>Uploads:</strong> #ui.e(app.media.notWritableHelp())#</li>
      </cfif>
      <cfif pretty>
        <li class="good"><strong>Links:</strong> pretty links (<code>/hello-world/</code>) are on.</li>
      <cfelse>
        <li class="ok"><strong>Links:</strong> pages are at <code>/index.cfm/hello-world/</code>. For <code>/hello-world/</code>, robots.txt and sitemap.xml at the site's root: in DotCF open Sites, this site, <strong>URL rewrite</strong>, switch it on and add the <em>Front controller</em> rule. DotCFPress notices on the next visit.</li>
      </cfif>
      <cfif aiReady>
        <li class="good"><strong>AI:</strong> #ui.e(app.llm.settings().provider)#, model #ui.e(app.llm.model())# · #numberFormat(usage.requests ?: 0)# requests so far.</li>
      <cfelse>
        <li class="ok"><strong>AI:</strong> not connected. <a href="settings.cfm?tab=ai">Connect a model</a> for image descriptions, content analysis and the writer.</li>
      </cfif>
      <li class="info"><strong>Administration:</strong> to let only some addresses open <code>/dp-admin/</code>, add it under DotCF, Sites, this site, Security, IP-restricted folders. The public site keeps working.</li>
    </ul>
  </section>
  <section class="panel">
    <div class="panel-head"><h2>Drafts</h2><a class="btn small" href="edit.cfm?type=post">New post</a></div>
    <cfif arrayLen(drafts)>
      <ul class="list">
        <cfloop array="#drafts#" item="d">
          <li><a href="edit.cfm?id=#d.id#">#ui.e(len(d.title) ? d.title : "(no title)")#</a> <span class="muted small">#d.type# · #ui.when(d.updated_at)#</span></li>
        </cfloop>
      </ul>
    <cfelse>
      <p class="muted">No drafts. <a href="ai.cfm">Let the AI writer start one</a> or <a href="edit.cfm?type=post">write a post</a>.</p>
    </cfif>
  </section>
</div>
</cfoutput>
<cfinclude template="_footer.cfm">
