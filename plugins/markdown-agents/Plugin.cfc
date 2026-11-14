/**
 * Markdown for AI agents: HTTP content negotiation. A request whose Accept header asks for text/markdown gets the
 * page's title and text as Markdown (Content-Type: text/markdown, Vary: Accept, X-Markdown-Word-Count); every other
 * request gets the page as usual (with Vary: Accept, so caches keep the two apart).
 *
 *   action  template_redirect  answers in Markdown and ends the request
 */
component extends="core.PluginBase" {

    public void function register(required any hooks) {
        arguments.hooks.addAction("template_redirect", this, "negotiate");
    }

    public void function negotiate(struct route = {}) {
        var r = arguments.route;
        var single = listFind("single,page", r.type ?: "") > 0 && isStruct(r.post ?: "");
        var listing = setting("listings") == true && listFind("home,posts,category,tag,taxonomy,typeArchive", r.type ?: "") > 0;
        if (!single && !listing) return;
        cfheader(name = "Vary", value = "Accept");
        if (!wantsMarkdown()) return;
        var md = single ? postMarkdown(r.post) : listingMarkdown(r);
        var words = arrayLen(reMatch("[^\s]+", md));
        cfheader(name = "X-Markdown-Word-Count", value = words);
        cfcontent(type = "text/markdown; charset=utf-8", reset = true);
        writeOutput(md);
        abort;
    }

    /** True when the client prefers Markdown to HTML (text/markdown listed, and not ranked below text/html). */
    private boolean function wantsMarkdown() {
        var accept = lCase(cgi.http_accept ?: "");
        if (!find("text/markdown", accept)) return false;
        var q = function(type) {
            for (var part in listToArray(accept)) {
                if (trim(listFirst(part, ";")) != type) continue;
                var m = reMatch("q=([0-9.]+)", part);
                return arrayLen(m) ? val(listLast(m[1], "=")) : 1;
            }
            return -1;
        };
        return q("text/markdown") >= q("text/html");
    }

    private string function postMarkdown(required struct post) {
        var app = variables.app;
        var html = app.content.render(arguments.post);
        var out = "## " & app.util.stripHtml(arguments.post.title) & chr(10) & chr(10);
        var desc = trim(arguments.post.seo_description ?: "");
        if (len(desc)) out &= "> " & desc & chr(10) & chr(10);
        return out & toMarkdown(html) & chr(10);
    }

    private string function listingMarkdown(required struct route) {
        var app = variables.app;
        var ctx = app.front.build(arguments.route);
        var out = "## " & app.options.get("site.title", "") & chr(10) & chr(10);
        for (var p in ctx.posts) {
            out &= "- [" & app.util.stripHtml(p.title) & "](" & absolute(app.router.postUrl(p)) & ")";
            var ex = trim(app.content.excerptOf(p, 30));
            if (len(ex)) out &= ": " & ex;
            out &= chr(10);
        }
        return out;
    }

    /** HTML as Markdown: headings, paragraphs, lists, links, images, emphasis, quotes, code and simple tables. */
    public string function toMarkdown(required string html) {
        var nl = chr(10);
        var s = arguments.html;
        s = reReplaceNoCase(s, "<(script|style|noscript|template|svg|form|button|nav)\b[\s\S]*?</\1\s*>", "", "all");
        s = reReplace(s, "<!--[\s\S]*?-->", "", "all");
        s = reReplace(s, "[\r\n\t]+", " ", "all");
        // Code first, kept as written.
        s = reReplaceNoCase(s, "<pre[^>]*>\s*(<code[^>]*>)?([\s\S]*?)(</code>)?\s*</pre>", nl & nl & "```" & nl & "\2" & nl & "```" & nl & nl, "all");
        s = reReplaceNoCase(s, "<code[^>]*>([\s\S]*?)</code>", "`\1`", "all");
        for (var level = 6; level >= 1; level--) s = reReplaceNoCase(s, "<h#level#[^>]*>([\s\S]*?)</h#level#>", nl & nl & repeatString("##", level) & " \1" & nl & nl, "all");
        // Images and links, with full addresses.
        for (var img in reMatchNoCase("<img\b[^>]*>", s)) {
            var src = attrOf(img, "src");
            s = replace(s, img, len(src) ? "![" & attrOf(img, "alt") & "](" & absolute(src) & ")" : "", "all");
        }
        s = reReplaceNoCase(s, "<picture[^>]*>|</picture>|<source[^>]*>", "", "all");
        var pos = 1;
        while (true) {
            var m = reFindNoCase("<a\b([^>]*)>([\s\S]*?)</a>", s, pos, true);
            if (m.pos[1] == 0) break;
            var attrs = mid(s, m.pos[2], m.len[2]);
            var text = trim(mid(s, m.pos[3], m.len[3]));
            var href = attrOf("<a " & attrs & ">", "href");
            var md = len(href) && len(text) && left(href, 1) != "##" ? "[" & text & "](" & absolute(href) & ")" : text;
            s = left(s, m.pos[1] - 1) & md & mid(s, m.pos[1] + m.len[1], len(s));
            pos = m.pos[1] + len(md);
        }
        s = reReplaceNoCase(s, "<(strong|b)\b[^>]*>\s*([\s\S]*?)\s*</\1>", "**\2**", "all");
        s = reReplaceNoCase(s, "<(em|i)\b[^>]*>\s*([\s\S]*?)\s*</\1>", "_\2_", "all");
        s = reReplaceNoCase(s, "<blockquote[^>]*>([\s\S]*?)</blockquote>", nl & nl & "> \1" & nl & nl, "all");
        // Tables: a row per line.
        s = reReplaceNoCase(s, "<t[hd][^>]*>([\s\S]*?)</t[hd]>", " \1 |", "all");
        s = reReplaceNoCase(s, "<tr[^>]*>", nl & "|", "all");
        s = reReplaceNoCase(s, "<li[^>]*>", nl & "- ", "all");
        s = reReplaceNoCase(s, "<br\s*/?>", nl, "all");
        s = reReplaceNoCase(s, "</?(p|div|section|article|figure|figcaption|ul|ol|table|thead|tbody|header|footer|aside|main|dl|dt|dd|hr)\b[^>]*>", nl & nl, "all");
        s = reReplace(s, "<[^>]+>", "", "all");
        s = replaceList(s, "&amp;,&lt;,&gt;,&quot;,&##39;,&nbsp;,&rsquo;,&lsquo;,&rdquo;,&ldquo;,&ndash;,&mdash;,&hellip;", "&,<,>,"",', ,’,‘,”,“,–,—,…");
        // Tidy the spacing.
        s = reReplace(s, "[ ]+", " ", "all");
        s = reReplace(s, " *\n *", nl, "all");
        s = reReplace(s, "\n{3,}", nl & nl, "all");
        // Bold around nothing.
        s = replace(s, "****", "", "all");
        return trim(s);
    }

    private string function attrOf(required string tag, required string name) {
        var m = reFindNoCase("\b" & arguments.name & "\s*=\s*(""([^""]*)""|'([^']*)')", arguments.tag, 1, true);
        if (m.pos[1] == 0) return "";
        return m.pos[3] > 0 ? mid(arguments.tag, m.pos[3], m.len[3]) : mid(arguments.tag, m.pos[4], m.len[4]);
    }

    private string function absolute(required string u) {
        if (reFindNoCase("^[a-z]+:", arguments.u)) return arguments.u;
        return reReplace(variables.app.siteUrl(), "/+$", "") & (left(arguments.u, 1) == "/" ? "" : "/") & arguments.u;
    }

}
