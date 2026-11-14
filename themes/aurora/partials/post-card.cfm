<cfset card = args.post>
<cfoutput>
<article class="card">
  <cfif dp.hasFeaturedImage(card)>
    <a class="card-image" href="#dp.permalink(card)#" tabindex="-1" aria-hidden="true">#dp.featuredImage(card, { sizes: "(min-width: 64rem) 22rem, (min-width: 40rem) 45vw, 100vw" })#</a>
  </cfif>
  <div class="card-body">
    <cfset cats = dp.categories(card)>
    <cfif arrayLen(cats)><p class="eyebrow"><a href="#cats[1].url#">#cats[1].name#</a></p></cfif>
    <h2 class="card-title"><a href="#dp.permalink(card)#">#dp.title(card)#</a></h2>
    <p class="card-excerpt">#dp.excerpt(card, 28)#</p>
    #dp.partial("meta", { post: card, compact: true })#
  </div>
</article>
</cfoutput>
