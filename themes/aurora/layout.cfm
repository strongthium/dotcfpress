<cfset accent = reFind("^##[0-9a-fA-F]{3,8}$", dp.setting("accentColor")) ? dp.setting("accentColor") : "##3b5bdb">
<cfoutput><!doctype html>
<html lang="#dp.lang()#">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light dark">
<meta name="theme-color" content="#accent#">
#dp.head()#
<link rel="stylesheet" href="#dp.asset('assets/style.css')#">
<style>:root{--accent:#accent#}</style>
</head>
<body class="#dp.bodyClass()#">
<a class="skip-link" href="##main">Skip to content</a>
<header class="site-header">
  <div class="wrap header-inner">
    <a class="brand" href="/" rel="home">#dp.logo("brand-logo")#</a>
    <button class="nav-toggle" type="button" aria-expanded="false" aria-controls="site-nav"><span class="visually-hidden">Menu</span><span aria-hidden="true">☰</span></button>
    <nav id="site-nav" class="site-nav" aria-label="Main">
      <cfif dp.hasMenu("primary")>#dp.menu("primary", "menu")#</cfif>
      #dp.searchForm()#
    </nav>
  </div>
</header>
<main id="main" tabindex="-1">
#dp.body()#
</main>
<footer class="site-footer">
  <div class="wrap footer-inner">
    <cfif dp.hasMenu("footer")><nav aria-label="Footer">#dp.menu("footer", "footer-menu")#</nav></cfif>
    #dp.socialLinks()#
    <p class="colophon">
      <cfif len(dp.setting("footerText"))>#dp.e(dp.setting("footerText"))#<cfelse>© #year(now())# #dp.site("title")#</cfif>
      · <a href="#dp.link('/feed/')#">RSS</a>
    </p>
  </div>
</footer>
#dp.footer()#
<script src="#dp.asset('assets/theme.js')#" defer></script>
</body>
</html>
</cfoutput>
