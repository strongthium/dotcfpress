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
lyAreas = arrayToList(arrayMap(listToArray(dp.setting("areas"), ","), function(a) { return trim(a); }), ", ");
lyFooterPage = val(dp.setting("footerPage")) ? lyApp.content.getPost(val(dp.setting("footerPage"))) : javacast("null", "");
lyBadges = !isNull(lyFooterPage) && lyFooterPage.status != "trash" ? lyApp.content.render(lyFooterPage) : "";
lyLogo = dp.logo("site-logo");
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
    <button class="nav-toggle" type="button" aria-expanded="false" aria-controls="site-nav"><span></span><span class="visually-hidden">Menu</span></button>
    <nav class="site-nav" id="site-nav" aria-label="Main">
      <cfif dp.hasMenu("primary")>#dp.partial("nav")#<cfelse><ul class="nav-list"><li><a class="nav-link" href="#dp.link('/')#">Home</a></li></ul></cfif>
    </nav>
  </div>
</header>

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
