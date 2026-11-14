/**
 * Example plugin: shows each kind of hook.
 *   action  footer       prints the progress bar's markup, style and script on posts
 *   filter  the_content  adds "Updated on …" to posts edited a day or more after they were published
 *   shortcode callout    [callout type="tip|note|warning" title="…"]text[/callout]
 */
component extends="core.PluginBase" {

    public void function register(required any hooks) {
        arguments.hooks.addAction("footer", this, "progressBar");
        arguments.hooks.addFilter("the_content", this, "updatedNote", 20);
        arguments.hooks.addShortcode("callout", this, "callout");
    }

    /** args: ctx, dp */
    public void function progressBar(struct ctx, any dp) {
        var type = arguments.ctx.route.type;
        if (type != "single" && !(type == "page" && setting("pages") == true)) return;
        var color = reFind("^##[0-9a-fA-F]{3,8}$", setting("barColor")) ? setting("barColor") : "var(--accent, ##3b5bdb)";
        writeOutput('<div class="rp-bar" aria-hidden="true"><span></span></div>'
            & '<style>.rp-bar{position:fixed;inset:0 0 auto 0;height:3px;z-index:100;pointer-events:none}'
            & '.rp-bar span{display:block;height:100%;width:100%;background:#color#;transform-origin:0 50%;transform:scaleX(0)}</style>'
            & '<script>(()=>{const s=document.querySelector(".rp-bar span");const c=document.querySelector(".entry-content")||document.body;'
            & 'const u=()=>{const r=c.getBoundingClientRect();const h=r.height-innerHeight;const p=h>0?Math.min(1,Math.max(0,-r.top/h)):1;s.style.transform="scaleX("+p+")"};'
            & 'addEventListener("scroll",u,{passive:true});addEventListener("resize",u);u()})()</script>');
    }

    /** args: value (the HTML), post */
    public string function updatedNote(required string value, struct post = {}) {
        if (setting("updatedNote") != true || (arguments.post.type ?: "") != "post") return arguments.value;
        var published = variables.app.util.parseDbDate(arguments.post.published_at);
        var updated = variables.app.util.parseDbDate(arguments.post.updated_at);
        if (!isDate(published) || !isDate(updated) || dateDiff("h", published, updated) < 24) return arguments.value;
        var stamp = dateFormat(updated, variables.app.options.get("site.dateFormat", "mmmm d, yyyy"));
        return '<p class="rp-updated"><small>Updated on <time datetime="#variables.app.util.isoDate(updated)#">#stamp#</time></small></p>' & arguments.value;
    }

    /** args: attrs, content */
    public string function callout(struct attrs = {}, string content = "") {
        var type = listFind("tip,note,warning", arguments.attrs.type ?: "") ? arguments.attrs.type : "note";
        var icons = { tip: "💡", note: "ℹ️", warning: "⚠️" };
        var title = arguments.attrs.title ?: uCase(left(type, 1)) & mid(type, 2, 20);
        var colors = { tip: "##2b8a3e", note: "##1971c2", warning: "##e67700" };
        return '<aside class="rp-callout rp-#type#" style="border-left:4px solid #colors[type]#;padding:.9rem 1.2rem;border-radius:10px;'
            & 'background:color-mix(in srgb,#colors[type]# 9%,transparent);margin:1.5rem 0" role="note">'
            & '<p style="margin:0 0 .3rem;font-weight:700">#icons[type]# #variables.app.util.e(title)#</p>'
            & '<div>#arguments.content#</div></aside>';
    }

}
