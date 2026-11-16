<!---
  The main menu: plain links, simple dropdowns, and one mega menu (Appearance, Customize, Main menu: the top-level
  item whose label matches). Parents become disclosure buttons; a parent's own page is repeated inside its panel.
  aria-current is "page" on the page being shown and "true" on its section (Portfolio while a project is open).
--->
<cfscript>
nvApp = dp.app();
nvItems = nvApp.hooks.applyFilters("menu_items", nvApp.options.get("menus.primary", []), { location: "primary" });
nvRoute = dp.ctx().route;
nvHere = nvApp.router.link(nvRoute.path ?: "/");
nvMega = lCase(trim(dp.setting("megaItem")));
nvFeedback = trim(dp.setting("feedbackCategory"));

// The section the page belongs to: projects to the portfolio, reviews to the testimonials page, articles to the blog.
nvSection = "";
if (dp.isSingle()) {
    nvPost = dp.post();
    if (nvPost.type == "portfolio") nvSection = "portfolio";
    else if (nvPost.type == "post") {
        nvSection = "blog";
        for (nvTerm in nvApp.content.termsOf(nvPost.id, "category")) if (nvTerm.slug == nvFeedback) nvSection = "testimonials";
    }
} else if (dp.type() == "typeArchive" or (dp.type() == "taxonomy" and (nvRoute.taxonomy ?: "") == "portfolio-category")) {
    nvSection = "portfolio";
} else if (dp.type() == "category") {
    nvSection = dp.term().slug == nvFeedback ? "testimonials" : "blog";
}
nvSectionPages = { portfolio: val(dp.setting("portfolioPage")), testimonials: val(dp.setting("testimonialsPage")), blog: val(dp.setting("blogPage")) };

nvIds = [];
for (nvItem in nvItems) {
    if (!isStruct(nvItem)) continue;
    if (val(nvItem.postId ?: 0)) arrayAppend(nvIds, val(nvItem.postId));
    for (nvKid in nvItem.children ?: []) if (isStruct(nvKid) and val(nvKid.postId ?: 0)) arrayAppend(nvIds, val(nvKid.postId));
}
nvApp.content.preloadPosts(nvIds);

nvHref = function(item) {
    if (val(item.postId ?: 0) > 0) {
        var p = nvApp.content.getPost(val(item.postId));
        return isNull(local.p) || p.status != "published" ? "" : nvApp.router.postUrl(p);
    }
    if (val(item.termId ?: 0) > 0) {
        var t = nvApp.content.getTermById(val(item.termId));
        return isNull(local.t) ? "" : nvApp.router.termUrl(t);
    }
    var u = trim(item.url ?: "");
    if (reFindNoCase("^\s*(javascript|data|vbscript):", u)) return "";
    return left(u, 1) == "/" ? nvApp.router.link(u) : u;
};
nvCurrent = function(item, href) {
    if (len(href) && (reReplace(href, "^https?://[^/]+", "") == nvHere || (href == "/" && dp.isFront()))) return "page";
    if (len(nvSection) && val(item.postId ?: 0) && val(item.postId) == nvSectionPages[nvSection]) return "true";
    return "";
};
nvAria = function(cur) { return len(cur) ? ' aria-current="' & cur & '"' : ''; };
nvTarget = function(item) { return (item.newTab ?: false) ? ' target="_blank" rel="noopener"' : ''; };
nvIcon = function(name) { return trim(nvApp.hooks.doShortcodes(' [sr_icon name="' & name & '"]')); };
nvTo = function(u) { u = trim(u); return reFindNoCase("^(https?:|mailto:|tel:)", u) ? dp.attr(u) : dp.link(u); };

nvHtml = '<ul class="nav-list">';
nvN = 0;
for (nvItem in nvItems) {
    if (!isStruct(nvItem)) continue;
    nvN++;
    nvLink = nvHref(nvItem);
    nvLabel = dp.e(nvItem.label ?: "");
    nvKids = [];
    for (nvKid in nvItem.children ?: []) if (isStruct(nvKid) and len(nvHref(nvKid))) arrayAppend(nvKids, nvKid);
    if (!arrayLen(nvKids)) {
        if (!len(nvLink)) continue;
        nvHtml &= '<li><a class="nav-link" href="' & dp.attr(nvLink) & '"' & nvAria(nvCurrent(nvItem, nvLink)) & nvTarget(nvItem) & '>' & nvLabel & '</a></li>';
        continue;
    }
    nvCur = nvCurrent(nvItem, nvLink);
    for (nvKid in nvKids) if (len(nvCurrent(nvKid, nvHref(nvKid)))) nvCur = "true";
    nvIsMega = len(nvMega) and lCase(trim(nvItem.label ?: "")) == nvMega;
    nvPanel = "sr-sub-" & nvN;
    nvHtml &= '<li class="has-sub' & (nvIsMega ? ' has-mega' : '') & '"><button class="nav-link' & (len(nvCur) ? ' is-current' : '') & '" type="button" aria-expanded="false" aria-controls="' & nvPanel & '">' & nvLabel & ' ' & nvIcon("chevron") & '</button>';
    if (nvIsMega) {
        nvHtml &= '<div class="mega" id="' & nvPanel & '"><div class="container mega__inner"><ul class="mega__grid" style="--mega-cols:' & min(5, arrayLen(nvKids)) & '">';
        for (nvKid in nvKids) {
            nvKidLink = nvHref(nvKid);
            nvThumb = "";
            nvDesc = trim(nvKid.description ?: "");
            if (val(nvKid.postId ?: 0)) {
                nvKidPost = nvApp.content.getPost(val(nvKid.postId));
                if (!isNull(variables.nvKidPost)) {
                    // The picture's own alt text, from the media library.
                    if (val(nvKidPost.featured_media_id)) nvThumb = dp.image(val(nvKidPost.featured_media_id), { sizes: "(max-width: 1023px) 64px, 16rem" });
                    if (!len(nvDesc)) nvDesc = trim(nvKidPost.excerpt ?: "");
                }
            }
            nvHtml &= '<li><a class="mega__card" href="' & dp.attr(nvKidLink) & '"' & nvAria(nvCurrent(nvKid, nvKidLink)) & '><span class="mega__thumb">' & nvThumb & '</span><span class="mega__title">' & dp.e(nvKid.label ?: "") & '</span>'
                & (len(nvDesc) ? '<span class="mega__desc">' & dp.e(nvApp.util.truncateWords(nvDesc, 16)) & '</span>' : '') & '</a></li>';
        }
        nvHtml &= '</ul><div class="mega__aside">';
        if (len(trim(dp.setting("megaEyebrow")))) nvHtml &= '<span class="eyebrow">' & dp.e(dp.setting("megaEyebrow")) & '</span>';
        if (len(trim(dp.setting("megaText")))) nvHtml &= '<p>' & dp.e(dp.setting("megaText")) & '</p>';
        if (len(trim(dp.setting("megaButton")))) nvHtml &= '<a class="btn btn--gold" href="' & nvTo(dp.setting("heroButtonUrl")) & '">' & dp.e(dp.setting("megaButton")) & '</a>';
        if (len(nvLink)) nvHtml &= '<a class="mega__all" href="' & dp.attr(nvLink) & '">All ' & dp.e(lCase(nvItem.label)) & ' ' & nvIcon("arrow") & '</a>';
        nvHtml &= '</div></div></div>';
    } else {
        nvHtml &= '<ul class="dropdown" id="' & nvPanel & '">';
        if (len(nvLink)) nvHtml &= '<li><a href="' & dp.attr(nvLink) & '"' & nvAria(nvCurrent(nvItem, nvLink)) & '>' & nvLabel & ' overview</a></li>';
        for (nvKid in nvKids) {
            nvKidLink = nvHref(nvKid);
            nvHtml &= '<li><a href="' & dp.attr(nvKidLink) & '"' & nvAria(nvCurrent(nvKid, nvKidLink)) & nvTarget(nvKid) & '>' & dp.e(nvKid.label ?: "") & '</a></li>';
        }
        nvHtml &= '</ul>';
    }
    nvHtml &= '</li>';
}
nvHtml &= '</ul>';
writeOutput(nvHtml);
</cfscript>
