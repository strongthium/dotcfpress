<cfparam name="pageTitle" default="Dashboard">
<cfparam name="nav" default="dashboard">
<cfparam name="extraHead" default="">
<cfscript>
navItems = [
    { id: "dashboard", label: "Dashboard", href: "index.cfm", can: "dashboard" },
    { id: "posts", label: "Posts", href: "posts.cfm?type=post", can: "posts" },
    { id: "pages", label: "Pages", href: "posts.cfm?type=page", can: "pages" },
    { id: "--types--" },
    { id: "media", label: "Media", href: "media.cfm", can: "media" },
    { id: "forms", label: "Forms", href: "forms.cfm", can: "forms" },
    { id: "terms", label: "Categories & tags", href: "terms.cfm", can: "terms" },
    { id: "ai", label: "AI writer", href: "ai.cfm", can: "posts" },
    { id: "appearance", label: "Appearance", href: "appearance.cfm", can: "themes" },
    { id: "menus", label: "Menus", href: "menus.cfm", can: "themes" },
    { id: "plugins", label: "Plugins", href: "plugins.cfm", can: "plugins" },
    { id: "users", label: "Users", href: "users.cfm", can: "users" },
    { id: "settings", label: "Settings", href: "settings.cfm", can: "settings" },
    { id: "import", label: "Import", href: "import.cfm", can: "settings" }
];
// Each content type other than posts and pages (Portfolio, Testimonials, and what themes and plugins add) after Pages.
at = 0;
for (i = 1; i <= arrayLen(navItems); i++) if (navItems[i].id == "--types--") at = i;
arrayDeleteAt(navItems, at);
for (ct in app.types.custom()) { arrayInsertAt(navItems, at, { id: "type-" & ct.key, label: ct.label, href: "posts.cfm?type=" & ct.key, can: "posts" }); at++; }
</cfscript>
<cfoutput><!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex, nofollow">
<meta name="color-scheme" content="light dark">
<title>#ui.e(pageTitle)# · #ui.e(app.options.get("site.title"))#</title>
<link rel="icon" href="#app.asset('dp-admin/assets/favicon.svg')#" type="image/svg+xml">
<link rel="stylesheet" href="#app.asset('dp-admin/assets/admin.css')#">
<script>window.DP = { csrf: #app.util.js(ui.csrfToken())#, siteUrl: #app.util.js(app.siteUrl())# };</script>
<script src="#app.asset('dp-admin/assets/admin.js')#" defer></script>
#extraHead#
</head>
<body<cfif ui.can("pages")> data-dp-editor</cfif>>
<div class="shell">
  <aside class="sidebar" id="sidebar">
    <a class="logo" href="index.cfm"><span class="logo-mark" aria-hidden="true"></span><span>#ui.e(app.options.get("site.title"))#</span></a>
    <nav aria-label="Administration">
      <ul>
        <cfloop array="#navItems#" item="item">
          <cfif ui.can(item.can)><li><a href="#item.href#"<cfif item.id eq nav> aria-current="page"</cfif>>#item.label#</a></li></cfif>
        </cfloop>
      </ul>
    </nav>
    <div class="sidebar-foot">
      <a href="#ui.attr(app.siteUrl())#/" target="_blank" rel="noopener">View site ↗</a>
    </div>
  </aside>
  <div class="main">
    <header class="topbar">
      <button class="btn ghost small menu-btn" type="button" data-toggle-sidebar aria-controls="sidebar" aria-expanded="false">Menu</button>
      <h1>#ui.e(pageTitle)#</h1>
      <div class="topbar-user">
        <a href="user-edit.cfm?id=#me.id#">#ui.e(me.name)#</a>
        <form method="post" action="logout.cfm">#ui.csrfField()#<button class="btn small ghost" type="submit">Sign out</button></form>
      </div>
    </header>
    <div class="content">
      #ui.takeFlash()#
</cfoutput>
