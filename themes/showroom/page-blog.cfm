<!---
  Blog: the page's own text, then articles (and projects, when Appearance, Customize says so), newest first, with page
  numbers. Posts in the reviews category belong to the Testimonials page and stay out.
--->
<cfscript>
bgApp = dp.app();
bgPer = val(dp.setting("blogPerPage"));
if (bgPer lt 3 or bgPer gt 48) bgPer = 12;
// Old addresses (/blog/?pg=3) move to /blog/page/3/.
if (structKeyExists(url, "pg")) location(dp.pageUrl(max(1, int(val(url.pg)))), false, 301);
bgPage = dp.pageNumber();
bgTypes = dp.setting("blogProjects") == true ? "post,portfolio" : "post";
bgExclude = [0];
bgFeedback = bgApp.content.getTerm("category", trim(dp.setting("feedbackCategory")));
if (!isNull(variables.bgFeedback)) bgExclude = bgApp.content.withChildren(bgFeedback.id);
bgWhere = " FROM {posts} p WHERE p.type IN (:types) AND p.status = 'published' AND p.published_at <= :now"
    & " AND p.id NOT IN (SELECT post_id FROM {post_terms} WHERE term_id IN (:ex))";
bgParams = { types: { value: bgTypes, list: true }, now: bgApp.util.dbDate(), ex: { value: arrayToList(bgExclude), list: true, cfsqltype: "integer" } };
bgTotal = val(bgApp.db.scalar("SELECT COUNT(*)" & bgWhere, bgParams, 0));
bgPages = max(1, ceiling(bgTotal / bgPer));
dp.paging(bgPages);
bgParams.n = { value: bgPer, cfsqltype: "integer" };
bgParams.o = { value: (bgPage - 1) * bgPer, cfsqltype: "integer" };
bgItems = bgTotal ? bgApp.db.rows("SELECT p.*" & bgWhere & " ORDER BY p.published_at DESC, p.id DESC LIMIT :n OFFSET :o", bgParams) : [];
bgApp.content.prime(bgItems);
bgApp.media.preload(arrayMap(bgItems, function(x) { return val(x.featured_media_id); }));
bgPageUrl = function(n) { return dp.pageUrl(n); };
</cfscript>
<cfoutput>
<article aria-labelledby="page-title">
  #dp.partial("page-head", { title: dp.title(), intro: dp.post().excerpt })#
  <cfif dp.hasContent()><div class="entry-builder entry-builder--padded">#dp.content()#</div></cfif>
  <section class="section section--alt" aria-label="Articles and projects">
    <div class="container">
      <cfif arrayLen(bgItems)>
        <div class="post-grid">
          <cfloop array="#bgItems#" item="bgItem">#dp.partial("post-card", { post: bgItem, kind: bgItem.type eq "portfolio" ? "project" : "article" })#</cfloop>
        </div>
        <cfif bgPages gt 1>
          <nav class="pagination" aria-label="Pages"><ul>
            <cfif bgPage gt 1><li><a rel="prev" href="#bgPageUrl(bgPage - 1)#">Newer</a></li></cfif>
            <cfloop from="1" to="#bgPages#" index="bgN">
              <cfif bgPages gt 9 and bgN gt 2 and bgN lt bgPages - 1 and abs(bgN - bgPage) gt 2>
                <cfif bgN eq 3 or bgN eq bgPages - 2><li class="gap" aria-hidden="true">…</li></cfif>
              <cfelseif bgN eq bgPage><li><span aria-current="page">#bgN#</span></li>
              <cfelse><li><a href="#bgPageUrl(bgN)#">#bgN#</a></li></cfif>
            </cfloop>
            <cfif bgPage lt bgPages><li><a rel="next" href="#bgPageUrl(bgPage + 1)#">Older</a></li></cfif>
          </ul></nav>
        </cfif>
      <cfelse>
        <p class="empty-state">There are no articles yet.</p>
      </cfif>
    </div>
  </section>
</article>
</cfoutput>
