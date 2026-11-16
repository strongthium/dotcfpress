<cfscript>
color = function(id, fallback) { var v = dp.setting(id); return reFind("^##[0-9a-fA-F]{3,8}$", v) ? v : fallback; };
accent = color("accentColor", "##d6ab60");
titleColor = color("titleColor", "##800000");
// Content width: Settings, Appearance (the grid that sections, listings and the footer line up on).
contentWidth = listFind("75rem,87.5rem,100rem", dp.setting("contentWidth")) ? dp.setting("contentWidth") : "75rem";
headerStyle = listFind("centered,standard,minimal", dp.setting("headerStyle")) ? dp.setting("headerStyle") : "centered";
menuStyle = dp.setting("menuStyle") == "side" ? "side" : "fullscreen";
phone = trim(dp.setting("phone"));
tel = reReplace(phone, "[^0-9+]", "", "all");
// The landing template puts the header over its first section.
overlay = dp.isPage() && dp.post().template == "page-landing.cfm";
ctaUrl = trim(dp.setting("ctaUrl"));
ctaHref = reFindNoCase("^(https?:|mailto:|tel:|##)", ctaUrl) ? dp.attr(ctaUrl) : dp.link(ctaUrl);
headerClasses = "site-header header-#headerStyle#" & (dp.setting("stickyHeader") ? " is-sticky" : "") & (overlay ? " is-over" : "");
showCta = dp.setting("cta") && !dp.is404() && !dp.isError() && len(trim(dp.setting("ctaTitle")));
lines = function(text) { return replace(dp.e(trim(text)), chr(10), "<br>", "all"); };
footerImage = dp.app().media.get(val(dp.setting("footerImage")));
// Appearance, Customize, Footer: a page whose content is the footer's (columns of logos, badges and text).
footerContent = "";
footerPage = val(dp.setting("footerPage")) ? dp.app().content.getPost(val(dp.setting("footerPage"))) : javacast("null", "");
if (!isNull(variables.footerPage) && footerPage.status != "trash") footerContent = dp.app().content.render(footerPage);
// Page transitions: the veil's picture (the setting's, else the logo).
transitions = dp.setting("pageTransitions") == true;
veil = "";
if (transitions) {
    veilMedia = dp.app().media.get(val(dp.setting("transitionImage")) ?: 0);
    if (isNull(variables.veilMedia)) veilMedia = dp.app().media.get(val(dp.app().options.get("site.logoMediaId", 0)));
    if (!isNull(variables.veilMedia)) veil = '<img src="' & dp.attr(dp.app().media.fileUrl(veilMedia, 640)) & '" alt="" width="' & veilMedia.width & '" height="' & veilMedia.height & '" decoding="async">';
}
</cfscript>
<cfoutput><!doctype html>
<html lang="#dp.lang()#">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light">
<meta name="theme-color" content="#accent#">
<cfif dp.setting("fonts") neq "system">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Open+Sans:ital,wght@0,300;0,400;0,600;0,700;1,400&family=Roboto:wght@400;700&display=swap">
</cfif>
#dp.head()#
<link rel="stylesheet" href="#dp.asset('assets/style.css')#">
<style>:root{--accent:#accent#;--title:#titleColor#;--wrap:#contentWidth#}<cfif transitions>@view-transition{navigation:auto}</cfif></style>
</head>
<body class="#dp.bodyClass('menu-' & menuStyle & (overlay ? ' has-header-over' : '') & (transitions ? ' has-transitions' : ''))#">
<a class="skip-link" href="##main">Skip to content</a>
<cfif dp.setting("topBar") and (len(trim(dp.setting("topBarText"))) or len(phone))>
  <div class="top-bar">
    <div class="wrap">#dp.e(dp.setting("topBarText"))#<cfif len(phone)> <a href="tel:#tel#">#dp.e(phone)#</a></cfif></div>
  </div>
</cfif>
<header class="#headerClasses#" data-header>
  <div class="wrap header-inner">
    <cfif headerStyle eq "centered">
      <button class="icon-button menu-button" type="button" aria-expanded="false" aria-controls="site-menu" data-menu-open>
        <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M3 6h18M3 12h18M3 18h18"/></svg><span class="menu-button-label">Menu</span>
      </button>
    </cfif>
    <a class="brand" href="/" rel="home">#dp.logo("brand-logo")#</a>
    <cfif headerStyle eq "standard" and dp.hasMenu("primary")>
      <nav class="primary-nav" aria-label="Main">#dp.menu("primary", "menu")#</nav>
    </cfif>
    <div class="header-tools">
      <cfif len(phone) and headerStyle neq "standard"><a class="header-phone" href="tel:#tel#"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6.6 3h3l1.5 4.5-2.2 1.4a11 11 0 0 0 6.2 6.2l1.4-2.2L21 14.4v3a2 2 0 0 1-2.2 2A17 17 0 0 1 4.6 5.2 2 2 0 0 1 6.6 3z"/></svg><span>#dp.e(phone)#</span></a></cfif>
      <cfif dp.setting("showSearch")>
        <button class="icon-button" type="button" aria-expanded="false" aria-controls="header-search" data-search-toggle>
          <svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="10.5" cy="10.5" r="6.5"/><path d="M15.5 15.5 21 21"/></svg><span class="visually-hidden">Search</span>
        </button>
      </cfif>
      <cfif headerStyle neq "centered">
        <button class="icon-button menu-button<cfif headerStyle eq 'standard'> only-small</cfif>" type="button" aria-expanded="false" aria-controls="site-menu" data-menu-open>
          <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M3 6h18M3 12h18M3 18h18"/></svg><span class="visually-hidden">Menu</span>
        </button>
      </cfif>
    </div>
  </div>
  <cfif dp.setting("showSearch")>
    <div class="header-search" id="header-search" hidden><div class="wrap">#dp.searchForm("Type and press Enter")#</div></div>
  </cfif>
</header>

<div class="menu-panel menu-panel-#menuStyle#" id="site-menu" hidden data-menu-panel>
  <div class="menu-panel-backdrop" data-menu-close></div>
  <div class="menu-panel-inner" role="dialog" aria-modal="true" aria-label="Menu">
    <button class="icon-button menu-close" type="button" data-menu-close>
      <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 5l14 14M19 5 5 19"/></svg><span class="visually-hidden">Close the menu</span>
    </button>
    <nav aria-label="Main">
      <cfif dp.hasMenu("primary")>#dp.menu("primary", "panel-menu")#<cfelse><ul class="panel-menu"><li><a href="/">Home</a></li></ul></cfif>
    </nav>
    <div class="menu-panel-extra">
      <cfif len(phone)><p class="panel-phone">#dp.e(dp.setting("topBarText"))# <a href="tel:#tel#">#dp.e(phone)#</a></p></cfif>
      #dp.socialLinks()#
    </div>
  </div>
</div>

<main id="main" tabindex="-1">
#dp.body()#
</main>

<cfif showCta>
  <section class="cta-band" aria-labelledby="cta-title">
    <div class="wrap">
      <h2 id="cta-title">#dp.e(dp.setting("ctaTitle"))#</h2>
      <cfif len(trim(dp.setting("ctaText")))><p>#dp.e(dp.setting("ctaText"))#</p></cfif>
      <div class="cta-actions">
        <cfif len(trim(dp.setting("ctaButton")))><a class="btn btn-dark" href="#ctaHref#">#dp.e(dp.setting("ctaButton"))#</a></cfif>
        <cfif len(phone)><a class="cta-phone" href="tel:#tel#">Or call us <strong>#dp.e(phone)#</strong></a></cfif>
      </div>
    </div>
  </section>
</cfif>

<footer class="site-footer">
  <cfif len(footerContent)>
  <div class="footer-page entry-content is-full wrap">#footerContent#</div>
  <cfelse>
  <div class="wrap footer-columns">
    <div class="footer-col footer-brand">
      <cfif isNull(variables.footerImage)><a class="brand" href="/" rel="home">#dp.logo("brand-logo")#</a><cfelse>#dp.app().media.picture(footerImage, { sizes: "12rem", class: "footer-image" })#</cfif>
      <cfif len(dp.site("tagline"))><p>#dp.site("tagline")#</p></cfif>
    </div>
    <cfif len(trim(dp.setting("footerAbout")))>
      <div class="footer-col">
        <h2>#dp.e(dp.setting("footerAboutTitle"))#</h2>
        <p>#lines(dp.setting("footerAbout"))#</p>
      </div>
    </cfif>
    <cfif len(trim(dp.setting("footerContact"))) or len(phone)>
      <div class="footer-col">
        <h2>#dp.e(dp.setting("footerContactTitle"))#</h2>
        <cfif len(trim(dp.setting("footerContact")))><p>#lines(dp.setting("footerContact"))#</p></cfif>
        <cfif len(phone)><p><a href="tel:#tel#">#dp.e(phone)#</a></p></cfif>
      </div>
    </cfif>
  </div>
  </cfif>
  <div class="footer-bottom">
    <div class="wrap">
      <p class="colophon"><cfif len(trim(dp.setting("footerText")))>#dp.e(dp.setting("footerText"))#<cfelse>© #year(now())# #dp.site("title")#</cfif></p>
      <cfif dp.hasMenu("footer")><nav aria-label="Footer">#dp.menu("footer", "footer-menu")#</nav></cfif>
      #dp.socialLinks()#
    </div>
  </div>
</footer>
<cfif transitions><div class="page-veil" aria-hidden="true" data-page-veil>#veil#<span class="page-veil-bar"></span></div></cfif>
<cfif dp.setting("backToTop")>
  <a class="back-to-top" href="##main" data-back-to-top><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6 14l6-6 6 6"/></svg><span class="visually-hidden">Back to the top</span></a>
</cfif>
#dp.footer()#
<script src="#dp.asset('assets/theme.js')#" defer></script>
</body>
</html>
</cfoutput>
