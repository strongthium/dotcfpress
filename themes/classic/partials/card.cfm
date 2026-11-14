<!--- A post or project in a listing: image first, then its category and title (in the list layout also the excerpt). A quote post shows its quote. --->
<cfset card = args.post>
<cfset taxKey = card.type eq "portfolio" ? "portfolio-category" : "category">
<cfset cats = dp.terms(taxKey, card)>
<cfset cardFormat = card.type eq "post" ? dp.format(card) : "standard">
<cfoutput>
<cfif cardFormat eq "quote">
<article class="project project-quote">
  <a class="project-quote-box" href="#dp.permalink(card)#">
    <span class="project-quote-mark" aria-hidden="true">“</span>
    <span class="project-quote-text">#dp.excerpt(card, 40)#</span>
    <span class="project-quote-by">#len(dp.meta("quoteAuthor", card)) ? dp.e(dp.meta("quoteAuthor", card)) : dp.title(card)#</span>
  </a>
</article>
<cfelse>
<article class="project">
  <a class="project-media" href="#dp.permalink(card)#" tabindex="-1" aria-hidden="true">
    <cfif dp.hasFeaturedImage(card)>#dp.featuredImage(card, { sizes: args.sizes ?: "(min-width: 75rem) 24rem, (min-width: 40rem) 45vw, 100vw" })#<cfelse><span class="project-placeholder"></span></cfif>
    <span class="project-view">View</span>
  </a>
  <div class="project-body">
    <cfif arrayLen(cats)><p class="eyebrow"><a href="#cats[1].url#">#cats[1].name#</a></p></cfif>
    <h2 class="project-title"><a href="#dp.permalink(card)#">#dp.title(card)#</a></h2>
    <cfif args.excerpt ?: false>
      <p class="project-excerpt">#dp.excerpt(card, 32)#</p>
      #dp.partial("meta", { post: card, compact: true })#
    </cfif>
  </div>
</article>
</cfif>
</cfoutput>
