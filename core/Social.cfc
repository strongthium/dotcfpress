/**
 * Social networks. A profile added in Settings, Social brings what that network reads from pages: X's twitter:site,
 * Facebook's article:publisher and fb:app_id, Mastodon's fediverse:creator and rel="me", Threads/Instagram/
 * LinkedIn/… as sameAs in the site's schema.org data. Share links are built for the networks switched on.
 * Every page gets the Open Graph and Twitter card basics from Seo whatever networks are set.
 */
component {

    public any function init(required any app) {
        variables.app = arguments.app;
        return this;
    }

    /** Networks a profile can be added for: id, label, an example address. */
    public array function networks() {
        return [
            { id: "x", label: "X (Twitter)", example: "https://x.com/yourname" },
            { id: "facebook", label: "Facebook", example: "https://www.facebook.com/yourpage" },
            { id: "instagram", label: "Instagram", example: "https://www.instagram.com/yourname" },
            { id: "threads", label: "Threads", example: "https://www.threads.net/@yourname" },
            { id: "linkedin", label: "LinkedIn", example: "https://www.linkedin.com/company/yourcompany" },
            { id: "youtube", label: "YouTube", example: "https://www.youtube.com/@yourchannel" },
            { id: "tiktok", label: "TikTok", example: "https://www.tiktok.com/@yourname" },
            { id: "pinterest", label: "Pinterest", example: "https://www.pinterest.com/yourname" },
            { id: "bluesky", label: "Bluesky", example: "https://bsky.app/profile/yourname.bsky.social" },
            { id: "mastodon", label: "Mastodon", example: "https://mastodon.social/@yourname" },
            { id: "github", label: "GitHub", example: "https://github.com/yourname" },
            { id: "reddit", label: "Reddit", example: "https://www.reddit.com/r/yourcommunity" },
            { id: "discord", label: "Discord", example: "https://discord.gg/invite" },
            { id: "twitch", label: "Twitch", example: "https://www.twitch.tv/yourname" },
            { id: "whatsapp", label: "WhatsApp", example: "https://whatsapp.com/channel/…" },
            { id: "telegram", label: "Telegram", example: "https://t.me/yourchannel" }
        ];
    }

    public array function shareNetworks() {
        return [
            { id: "x", label: "X" }, { id: "facebook", label: "Facebook" }, { id: "linkedin", label: "LinkedIn" },
            { id: "bluesky", label: "Bluesky" }, { id: "threads", label: "Threads" }, { id: "reddit", label: "Reddit" },
            { id: "pinterest", label: "Pinterest" }, { id: "whatsapp", label: "WhatsApp" }, { id: "telegram", label: "Telegram" },
            { id: "email", label: "Email" }
        ];
    }

    /** The site's profiles: [{network, url, label}] (only those with an address). */
    public array function profiles() {
        var out = [];
        for (var p in variables.app.options.get("social.profiles", [])) {
            if (!isStruct(p) || !len(trim(p.url ?: "")) || !reFindNoCase("^https://", trim(p.url))) continue;
            var label = p.network;
            for (var n in networks()) if (n.id == p.network) label = n.label;
            arrayAppend(out, { network: p.network, url: trim(p.url), label: label });
        }
        return out;
    }

    public array function sameAs() {
        return arrayMap(profiles(), function(p) { return p.url; });
    }

    /** Tags particular networks read (the general Open Graph and Twitter card tags come from Seo). */
    public array function metaTags(struct ctx = {}) {
        var util = variables.app.util;
        var tags = [];
        var xHandle = trim(variables.app.options.get("social.xHandle", ""));
        for (var p in profiles()) {
            switch (p.network) {
                case "x":
                    if (!len(xHandle)) xHandle = "@" & listLast(reReplace(p.url, "/+$", ""), "/");
                    break;
                case "facebook":
                    if (structKeyExists(arguments.ctx, "post") && arguments.ctx.post.type == "post")
                        arrayAppend(tags, '<meta property="article:publisher" content="#util.attr(p.url)#">');
                    break;
                case "mastodon":
                    var m = reMatchNoCase("^https://([^/]+)/@([^/?##]+)", p.url);
                    if (arrayLen(m)) {
                        var host = reReplace(p.url, "^https://([^/]+)/.*$", "\1");
                        var user = reReplace(p.url, "^https://[^/]+/@([^/?##]+).*$", "\1");
                        arrayAppend(tags, '<meta name="fediverse:creator" content="@#util.attr(user)#@#util.attr(host)#">');
                    }
                    arrayAppend(tags, '<link rel="me" href="#util.attr(p.url)#">');
                    break;
                case "bluesky":
                case "github":
                case "threads":
                    arrayAppend(tags, '<link rel="me" href="#util.attr(p.url)#">');
                    break;
            }
        }
        if (len(xHandle)) {
            if (left(xHandle, 1) != "@") xHandle = "@" & xHandle;
            arrayAppend(tags, '<meta name="twitter:site" content="#util.attr(xHandle)#">');
        }
        var appId = trim(variables.app.options.get("social.facebookAppId", ""));
        if (len(appId)) arrayAppend(tags, '<meta property="fb:app_id" content="#util.attr(appId)#">');
        return tags;
    }

    /** Share links for a page: [{id, label, href}] for the networks switched on in Settings, Social. */
    public array function shareLinks(required string pageUrl, string title = "", string imageUrl = "") {
        var u = encodeForURL(arguments.pageUrl);
        var t = encodeForURL(arguments.title);
        var both = encodeForURL(arguments.title & " " & arguments.pageUrl);
        var hrefs = {
            x: "https://x.com/intent/post?url=#u#&text=#t#",
            facebook: "https://www.facebook.com/sharer/sharer.php?u=#u#",
            linkedin: "https://www.linkedin.com/sharing/share-offsite/?url=#u#",
            bluesky: "https://bsky.app/intent/compose?text=#both#",
            threads: "https://www.threads.net/intent/post?text=#both#",
            reddit: "https://www.reddit.com/submit?url=#u#&title=#t#",
            pinterest: "https://www.pinterest.com/pin/create/button/?url=#u#&description=#t#" & (len(arguments.imageUrl) ? "&media=" & encodeForURL(arguments.imageUrl) : ""),
            whatsapp: "https://wa.me/?text=#both#",
            telegram: "https://t.me/share/url?url=#u#&text=#t#",
            email: "mailto:?subject=#t#&body=#u#"
        };
        var out = [];
        var labels = {};
        for (var n in shareNetworks()) labels[n.id] = n.label;
        for (var id in variables.app.options.get("social.share", [])) {
            if (structKeyExists(hrefs, id)) arrayAppend(out, { id: id, label: labels[id] ?: id, href: hrefs[id] });
        }
        return out;
    }

}
