<cfscript>
lyApp = dp.app();
// A space first: DotCFPress before the Hooks.doShortcodes fix failed on a shortcode at the very start of the text.
lySc = function(code) { return trim(lyApp.hooks.doShortcodes(" " & code)); };
lyPhone = trim(dp.setting("phone"));
lyTel = "tel:" & reReplace(lyPhone, "[^0-9+]", "", "all");
lyBody = dp.body();
// The contact band: on by default; not on Canvas pages, error pages, or where the layout already ends with one.
lyTemplate = dp.isPage() ? dp.post().template : "";
lyBand = dp.setting("band") == true and not dp.is404() and not dp.isError() and lyTemplate neq "page-canvas.cfm" and not findNoCase("sr-contact-band", lyBody);
// The search button and its dialog (Customize, Header).
lySearch = dp.setting("search") == true;
lyAreas = arrayToList(arrayMap(listToArray(dp.setting("areas"), ","), function(a) { return trim(a); }), ", ");
lyFooterPage = val(dp.setting("footerPage")) ? lyApp.content.getPost(val(dp.setting("footerPage"))) : javacast("null", "");
lyBadges = !isNull(variables.lyFooterPage) && lyFooterPage.status != "trash" ? lyApp.content.render(lyFooterPage) : "";
// The logo's height (Appearance, Customize, Header), passed to the stylesheet as --logo-h and --logo-h-sm.
lyNum = function(v, d, lo, hi) { var n = isNumeric(trim(v)) ? round(val(trim(v))) : d; return min(max(n, lo), hi); };
lyLogoH = lyNum(dp.setting("logoHeight"), 34, 20, 160);
lyLogoHSm = lyNum(dp.setting("logoHeightMobile"), 56, 16, 100);
lyLogoMedia = lyApp.media.get(val(lyApp.options.get("site.logoMediaId", 0)));
// Optional phone version (Appearance, Customize, Header): a stacked or squarer logo that can stand taller on a narrow screen.
lyLogoMobile = val(dp.setting("logoMobile")) ? lyApp.media.get(val(dp.setting("logoMobile"))) : javacast("null", "");
if (!isNull(variables.lyLogoMobile) && left(lyLogoMobile.mime, 6) != "image/") lyLogoMobile = javacast("null", "");
// sizes: the width the logo is shown at (its height times its proportions), so a taller logo gets a sharp enough copy.
lyShownW = function(m, h) { return m.height > 0 ? ceiling(h * m.width / m.height) : 240; };
lyPhoneSizes = function(m) { return "min(calc(100vw - 70px), #lyShownW(m, lyLogoHSm)#px)"; };
if (isNull(variables.lyLogoMedia) && isNull(variables.lyLogoMobile)) {
    lyLogo = dp.logo("site-logo");
} else if (isNull(variables.lyLogoMobile)) {
    lyLogo = lyApp.media.picture(lyLogoMedia, { alt: lyApp.options.get("site.title"), class: "site-logo",
        sizes: "(max-width: 599px) #lyPhoneSizes(lyLogoMedia)#, #max(lyShownW(lyLogoMedia, lyLogoH), 120)#px", eager: true });
} else {
    // Art direction: one <picture>, the phone logo below 600 pixels, the main logo above (only one is downloaded).
    lySources = function(m, media, sizes) {
        var u = lyApp.util;
        var v = m.variants;
        var mq = len(media) ? ' media="#media#"' : "";
        var dims = m.width > 0 ? ' width="#m.width#" height="#m.height#"' : "";
        var out = "";
        if (isStruct(v) && arrayLen(v.webp ?: [])) {
            var set = [];
            for (var x in v.webp) arrayAppend(set, "/" & x.file & " " & x.w & "w");
            out &= '<source#mq# type="image/webp" srcset="#u.attr(arrayToList(set, ', '))#" sizes="#u.attr(sizes)#"#dims#>';
        }
        var fb = isStruct(v) && isStruct(v.fallback ?: "") ? v.fallback.file : m.file;
        return { sources: out, fallback: "/" & fb, dims: dims };
    };
    lyMain = isNull(variables.lyLogoMedia) ? lyLogoMobile : lyLogoMedia;
    lyPhone = lySources(lyLogoMobile, "(max-width: 599px)", lyPhoneSizes(lyLogoMobile));
    lyWide = lySources(lyMain, "", "#max(lyShownW(lyMain, lyLogoH), 120)#px");
    lyLogo = '<picture>' & lyPhone.sources & '<source media="(max-width: 599px)" srcset="#lyApp.util.attr(lyPhone.fallback)#"#lyPhone.dims#>' & lyWide.sources
        & '<img src="#lyApp.util.attr(lyWide.fallback)#" alt="#lyApp.util.attr(lyApp.options.get("site.title"))#"#lyWide.dims# class="site-logo" loading="eager" fetchpriority="high" decoding="async"></picture>';
}
</cfscript>
<cfoutput><!doctype html>
<html lang="#dp.lang()#">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="theme-color" content="##7a5b1e">
<script>document.documentElement.classList.add('js');</script>
#dp.head()#
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Open+Sans:ital,wght@0,400;0,600;0,700;1,400&family=Raleway:wght@200;300;400;500;600&display=swap">
<link rel="stylesheet" href="#dp.asset('assets/style.css')#">
<style>:root { --logo-h: #lyLogoH#px; --logo-h-sm: #lyLogoHSm#px; }</style>
</head>
<body class="#dp.bodyClass()#">
<a class="skip-link" href="##main">Skip to content</a>

<div class="topbar">
  <div class="container">
    <ul>
      <cfif len(lyPhone)><li><a href="#lyTel#">#lySc('[sr_icon name="phone"]')#<span>#dp.e(lyPhone)#</span></a></li></cfif>
      <cfif len(trim(dp.setting("hours")))><li class="hide-sm">#lySc('[sr_icon name="clock"]')#<span>#dp.e(listFirst(trim(dp.setting("hours")), chr(10)))#</span></li></cfif>
      <cfif len(lyAreas)><li class="hide-sm hide-md">#lySc('[sr_icon name="pin"]')#<span>Serving #dp.e(lyAreas)#</span></li></cfif>
    </ul>
    #dp.socialLinks()#
  </div>
</div>

<header class="site-header">
  <div class="container">
    <a class="logo<cfif len(lyLogo)> logo--img</cfif>" href="#dp.link('/')#" rel="home"><cfif len(lyLogo)>#lyLogo#<cfelse>#dp.site("title")#</cfif></a>
    <cfif lySearch><button class="search-toggle" type="button" aria-haspopup="dialog" aria-expanded="false" aria-controls="site-search" title="Search (/)"><span class="visually-hidden">Search the site</span>#lySc('[sr_icon name="search"]')#</button></cfif>
    <button class="nav-toggle" type="button" aria-expanded="false" aria-controls="site-nav"><span></span><span class="visually-hidden">Menu</span></button>
    <nav class="site-nav" id="site-nav" aria-label="Main">
      <cfif dp.hasMenu("primary")>#dp.partial("nav")#<cfelse><ul class="nav-list"><li><a class="nav-link" href="#dp.link('/')#">Home</a></li></ul></cfif>
    </nav>
  </div>
</header>
<cfif lySearch>
<dialog class="search-dialog" id="site-search" aria-labelledby="site-search-label">
  <form class="search-dialog__form" role="search" method="get" action="#lyApp.router.pretty() ? '/' : '/index.cfm'#">
    <label class="search-dialog__label" id="site-search-label" for="site-search-q">Search kitchens, bathrooms, projects and articles</label>
    <div class="search-dialog__row">
      <input id="site-search-q" type="search" name="s" value="#dp.attr(dp.isSearch() ? dp.ctx().query : '')#" placeholder="What are you looking for?" autocomplete="off" enterkeyhint="search" required>
      <button class="search-dialog__go" type="submit"><span class="visually-hidden">Search</span>#lySc('[sr_icon name="search"]')#</button>
    </div>
  </form>
  <button class="search-dialog__close" type="button"><span class="visually-hidden">Close search</span>#lySc('[sr_icon name="close"]')#</button>
</dialog>
</cfif>

<main id="main" tabindex="-1">
#lyBody#
<cfif lyBand>#lySc("[sr_contact_band]")#</cfif>
</main>

<footer class="site-footer">
  <div class="container footer-main">
    <div>
      <a class="logo" href="#dp.link('/')#" rel="home">#dp.site("title")#</a>
      <cfif len(trim(dp.setting("footerAbout")))><p>#dp.e(dp.setting("footerAbout"))#</p><cfelseif len(dp.site("tagline"))><p>#dp.site("tagline")#</p></cfif>
      #dp.socialLinks()#
    </div>
    <cfif dp.hasMenu("footer")><nav aria-labelledby="ft-services"><h2 id="ft-services">Services</h2>#dp.menu("footer", "footer-links")#</nav></cfif>
    <cfif dp.hasMenu("company")><nav aria-labelledby="ft-company"><h2 id="ft-company">Company</h2>#dp.menu("company", "footer-links")#</nav></cfif>
    <div>
      <h2>Visit the Showroom</h2>
      #lySc("[sr_contact_details]")#
    </div>
  </div>
  <cfif len(trim(lyBadges))><div class="container footer-badges">#lyBadges#</div></cfif>
  <div class="footer-bottom">
    <div class="container">
      <p><cfif len(trim(dp.setting("footerText")))>#dp.e(dp.setting("footerText"))#<cfelse>&copy; #year(now())# #dp.site("title")#. All rights reserved.</cfif></p>
      <cfif dp.hasMenu("legal")><nav aria-label="Legal">#dp.menu("legal", "menu")#</nav></cfif>
    </div>
  </div>
</footer>
#dp.footer()#
<script src="#dp.asset('assets/theme.js')#" defer></script>
</body>
</html>
</cfoutput>
