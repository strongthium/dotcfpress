<!---
  A project profile: title band, cover photo with the key facts, the story beside a booking card, the photo gallery
  (opens in a viewer), before and after (when the project has both photos), previous and next, and more projects.
--->
<cfscript>
spApp = dp.app();
spPost = dp.post();
spSub = trim(dp.meta("subtitle", spPost, ""));
spCats = spApp.content.termsOf(spPost.id, "portfolio-category");
spCat = arrayLen(spCats) ? spCats[1] : javacast("null", "");
for (spC in spCats) if (val(spC.parent_id) eq 0) spCat = spC;
spFields = dp.fields();
spWhere = "";
for (spF in spFields) if (spF.label eq "Location") spWhere = spF.value;
spEyebrow = arrayToList(arrayFilter([isNull(variables.spCat) ? "" : dp.e(spCat.name), spWhere], function(x) { return len(x); }), " · ");
spPortfolio = val(dp.setting("portfolioPage")) ? spApp.content.getPost(val(dp.setting("portfolioPage"))) : javacast("null", "");
spPortfolioUrl = isNull(variables.spPortfolio) ? dp.link("/portfolio-item/") : dp.permalink(spPortfolio);
spTrail = [ { name: isNull(variables.spPortfolio) ? "Portfolio" : dp.title(spPortfolio), url: spPortfolioUrl } ];
if (!isNull(variables.spCat)) arrayAppend(spTrail, { name: dp.e(spCat.name), url: spApp.router.termUrl(spCat) });
arrayAppend(spTrail, { name: dp.title(), url: "" });
spImages = dp.gallery();
spVisible = 5;
spExtra = max(0, arrayLen(spImages) - spVisible);
spBefore = spApp.media.get(val(dp.meta("before", spPost, 0)));
spAfterId = val(dp.meta("after", spPost, 0));
spAfter = spApp.media.get(spAfterId ? spAfterId : val(spPost.featured_media_id));
spAdj = dp.adjacent();
spRelated = dp.related(spPost, 3);
spTags = spApp.content.termsOf(spPost.id, "portfolio-tag");
spPhone = trim(dp.setting("phone"));
spIcon = function(n) { return trim(spApp.hooks.doShortcodes(' [sr_icon name="' & n & '"]')); };
spTo = function(u) { u = trim(u); return reFindNoCase("^(https?:|mailto:|tel:)", u) ? dp.attr(u) : dp.link(u); };
</cfscript>
<cfoutput>
<article class="project-profile" aria-labelledby="page-title">
  #dp.partial("page-head", { title: dp.title(), eyebrow: spEyebrow, intro: spSub, trail: spTrail, class: "project-head" })#

  <cfif dp.hasFeaturedImage() or arrayLen(spFields)>
  <div class="container project-cover">
    <cfif dp.hasFeaturedImage()><figure>#dp.featuredImage(spPost, { sizes: "(max-width: 1180px) 100vw, 1116px", eager: true })#</figure></cfif>
    <cfif arrayLen(spFields) or not isNull(variables.spCat)>
    <dl class="facts"<cfif not dp.hasFeaturedImage()> style="margin-top:0"</cfif>>
      <cfif not isNull(variables.spCat)><div><dt>Project</dt><dd>#dp.e(spCat.name)#</dd></div></cfif>
      <cfloop array="#spFields#" item="spF"><div><dt>#spF.label#</dt><dd>#spF.value#</dd></div></cfloop>
    </dl>
    </cfif>
  </div>
  </cfif>

  <div class="container project-body">
    <div class="prose entry">#dp.content()#</div>
    <aside class="specs-card" aria-labelledby="specs-title">
      <h2 id="specs-title">Like this project?</h2>
      <p class="specs-card__note">Planning something similar? We design, build and install every project ourselves.</p>
      <a class="btn btn--dark" href="#spTo(dp.setting('heroButtonUrl'))#">#dp.e(dp.setting("heroButton"))#</a>
      <cfif len(spPhone)><a class="specs-card__call" href="tel:#reReplace(spPhone, '[^0-9+]', '', 'all')#">or call #dp.e(spPhone)#</a></cfif>
      <a class="link-arrow" href="#spPortfolioUrl#">Back to the portfolio #spIcon("arrow")#</a>
    </aside>
  </div>

  <cfif arrayLen(spTags)>
  <nav class="container project-tags" aria-labelledby="project-tags-title">
    <h2 id="project-tags-title">More projects like this</h2>
    <ul class="tag-list"><cfloop array="#spTags#" item="spT"><li><a href="#spApp.router.termUrl(spT)#">#dp.e(spT.name)#</a></li></cfloop></ul>
  </nav>
  </cfif>

  <cfif arrayLen(spImages)>
  <section class="section section--alt" aria-labelledby="gallery-title">
    <div class="container">
      <header class="section-head">
        <h2 id="gallery-title">Project Gallery</h2>
        <p>#arrayLen(spImages)# photos. Select one to view it full size.</p>
      </header>
      <ul class="gallery">
        <cfloop from="1" to="#arrayLen(spImages)#" index="spI">
          <cfset spImg = spImages[spI]>
          <li<cfif spI gt spVisible> hidden</cfif>>
            <button class="gallery__btn" type="button" data-full="#dp.imageUrl(spImg, 1600)#" data-caption="#dp.attr(len(spImg.caption ?: '') ? spImg.caption : '')#">
              <span class="visually-hidden">View larger: </span>
              #dp.image(spImg, { alt: len(spImg.alt ?: "") ? spImg.alt : "Photo " & spI & " of " & dp.title(), sizes: spI eq 1 ? "(max-width: 599px) 100vw, 560px" : "(max-width: 599px) 50vw, 280px" })#
              <cfif spExtra and spI eq spVisible><span class="gallery__more" aria-hidden="true">+#spExtra# more</span></cfif>
            </button>
          </li>
        </cfloop>
      </ul>
    </div>
    <dialog class="lightbox" aria-label="Photo viewer">
      <figure>
        <img src="data:," alt="">
        <figcaption><span class="lightbox__caption"></span><span class="lightbox__count"></span></figcaption>
      </figure>
      <button class="lightbox__btn lightbox__prev" type="button" aria-label="Previous photo">#spIcon("prev")#</button>
      <button class="lightbox__btn lightbox__next" type="button" aria-label="Next photo">#spIcon("next")#</button>
      <button class="lightbox__btn lightbox__close" type="button" aria-label="Close the photo viewer">#spIcon("close")#</button>
    </dialog>
  </section>
  </cfif>

  <cfif not isNull(variables.spBefore) and not isNull(variables.spAfter)>
  <section class="section" aria-labelledby="ba-title">
    <div class="container">
      <header class="section-head"><h2 id="ba-title">Before &amp; After</h2><p>Drag the handle, or use the arrow keys, to compare.</p></header>
      <div class="ba">
        #dp.image(spAfter, { alt: "After", sizes: "(max-width: 1023px) 100vw, 980px" })#
        <div class="ba__before">#dp.image(spBefore, { alt: "Before", sizes: "(max-width: 1023px) 100vw, 980px" })#</div>
        <input class="ba__range" type="range" min="0" max="100" value="50" aria-label="Before and after: amount of the before photo shown">
        <span class="ba__divider" aria-hidden="true"></span>
        <span class="ba__label ba__label--before" aria-hidden="true">Before</span><span class="ba__label ba__label--after" aria-hidden="true">After</span>
      </div>
    </div>
  </section>
  </cfif>

  <cfif structCount(spAdj.prev) or structCount(spAdj.next)>
  <nav class="container project-pager" aria-label="More projects">
    <cfif structCount(spAdj.prev)><a href="#spAdj.prev.url#" rel="prev"><span>Previous project</span><strong>#spAdj.prev.title#</strong></a><cfelse><span></span></cfif>
    <cfif structCount(spAdj.next)><a href="#spAdj.next.url#" rel="next"><span>Next project</span><strong>#spAdj.next.title#</strong></a></cfif>
  </nav>
  </cfif>

  <cfif arrayLen(spRelated)>
  <section class="section" aria-labelledby="related-title">
    <div class="container">
      <header class="section-head"><h2 id="related-title">More Projects</h2></header>
      <div class="portfolio"><cfloop array="#spRelated#" item="spR">#dp.partial("project-tile", { post: spR })#</cfloop></div>
      <p class="section-more"><a class="btn btn--dark" href="#spPortfolioUrl#">See the whole portfolio</a></p>
    </div>
  </section>
  </cfif>
</article>
</cfoutput>
