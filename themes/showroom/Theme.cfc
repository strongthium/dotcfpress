/**
 * Showroom theme: shortcodes for the business details (one place to change the phone number or the hours),
 * the contact band and card, and helpers the templates reach through dp.app().hooks.doShortcodes("[sr_…]").
 *
 *   [sr_contact_band]       the dark "Start your project" band with the showroom card (title="…" text="…" to override)
 *   [sr_contact_card]       only the card: phone, address, hours, button (for a page builder column)
 *   [sr_contact_details]    the showroom details as a list (phone, address, hours, email, directions)
 *   [sr_phone] [sr_email] [sr_address] [sr_hours] [sr_areas]
 *   [sr_icon name="phone"]  phone, mail, pin, clock, arrow, quote, search, chevron, prev, next, close
 */
component extends="core.ThemeBase" {

    public void function register(required any hooks) {
        var h = arguments.hooks;
        h.addShortcode("sr_contact_band", this, "scContactBand");
        h.addShortcode("sr_contact_card", this, "scContactCard");
        h.addShortcode("sr_contact_details", this, "scContactDetails");
        h.addShortcode("sr_phone", this, "scPhone");
        h.addShortcode("sr_email", this, "scEmail");
        h.addShortcode("sr_address", this, "scAddress");
        h.addShortcode("sr_hours", this, "scHours");
        h.addShortcode("sr_areas", this, "scAreas");
        h.addShortcode("sr_icon", this, "scIcon");
        h.addFilter("body_class", this, "bodyClasses");
        h.addFilter("shows_testimonials", this, "showsTestimonials");
        h.addAction("head", this, "headTags");
        h.addAction("template_redirect", this, "portfolioArchive");
    }

    /**
     * /portfolio-item/ lists every project, as the Portfolio page (theme setting) does: once that page is set and
     * published, the listing moves there for good (301), so search engines see one page and not two copies.
     */
    public void function portfolioArchive(struct route = {}) {
        var r = arguments.route;
        if ((r.type ?: "") != "typeArchive" || (r.postType ?: "") != "portfolio") return;
        var id = val(setting("portfolioPage"));
        if (id <= 0) return;
        var page = variables.app.content.getPost(id);
        if (isNull(local.page) || page.status != "published") return;
        cflocation(url = variables.app.router.postUrl(page), addtoken = false, statuscode = 301);
    }

    // ---------------------------------------------------------------- hooks

    /** sr-kind-project / -testimonial / -article on single items, so styles can tell them apart. */
    public array function bodyClasses(required array value, struct ctx = {}) {
        var post = arguments.ctx.post ?: "";
        if (isStruct(post) && (arguments.ctx.route.type ?: "") == "single") arrayAppend(arguments.value, "sr-kind-" & kindOf(post));
        return arguments.value;
    }

    /** The Testimonials page (theme setting, or a page on its template) lists every testimonial. */
    public boolean function showsTestimonials(required boolean value, struct ctx = {}) {
        if (arguments.value) return true;
        var post = arguments.ctx.post ?: "";
        if (!isStruct(post) || post.type != "page") return false;
        return post.id == val(setting("testimonialsPage")) || (post.template ?: "") == "page-testimonials.cfm";
    }

    /** The fonts, loaded before the stylesheet asks for them. */
    public void function headTags(struct ctx = {}, any dp) {
        writeOutput('<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>' & chr(10));
    }

    // ---------------------------------------------------------------- shortcodes

    public string function scContactBand(struct attrs = {}, string content = "") {
        var a = arguments.attrs;
        var id = "sr-band-" & left(lCase(replace(createUUID(), "-", "", "all")), 6);
        var eyebrow = a.eyebrow ?: setting("bandEyebrow");
        var title = a.title ?: setting("bandTitle");
        var text = a.text ?: setting("bandText");
        return '<section class="dark-band sr-contact-band" aria-labelledby="#id#"><div class="container"><div>'
            & (len(trim(eyebrow)) ? '<span class="eyebrow">#e(eyebrow)#</span>' : '')
            & '<h2 id="#id#">#e(title)#</h2>'
            & (len(trim(text)) ? '<p>#e(text)#</p>' : '')
            & '</div>' & scContactCard() & '</div></section>';
    }

    public string function scContactCard(struct attrs = {}, string content = "") {
        var phone = trim(setting("phone"));
        var meta = [];
        var addr = trim(setting("address"));
        if (len(addr)) arrayAppend(meta, e(listFirst(addr, chr(10))));
        var hours = listToArray(trim(setting("hours")), chr(10));
        if (arrayLen(hours)) arrayAppend(meta, e(hours[1]));
        var button = trim(setting("bandButton"));
        return '<div class="contact-card"><span class="contact-card__label">Call the showroom</span>'
            & (len(phone) ? '<a class="contact-card__phone" href="#tel()#">#e(phone)#</a>' : '')
            & (arrayLen(meta) ? '<p class="contact-card__meta">#arrayToList(meta, "<br>")#</p>' : '')
            & (len(button) ? '<a class="btn btn--gold" href="#href(setting("bandUrl"))#">#e(button)#</a>' : '')
            & '</div>';
    }

    public string function scContactDetails(struct attrs = {}, string content = "") {
        var items = [];
        var phone = trim(setting("phone"));
        if (len(phone)) arrayAppend(items, '<li>#icon("phone")#<a href="#tel()#">#e(phone)#</a></li>');
        var addr = trim(setting("address"));
        if (len(addr)) {
            var where = lines(addr);
            if (len(trim(setting("mapUrl")))) where &= '<br><a href="#href(setting("mapUrl"))#" rel="noopener" target="_blank">Get directions</a>';
            arrayAppend(items, '<li>#icon("pin")#<span>#where#</span></li>');
        }
        if (len(trim(setting("hours")))) arrayAppend(items, '<li>#icon("clock")#<span>#lines(setting("hours"))#</span></li>');
        var mail = trim(setting("email"));
        if (len(mail)) arrayAppend(items, '<li>#icon("mail")#<a href="mailto:#attr(mail)#">#e(mail)#</a></li>');
        return arrayLen(items) ? '<ul class="footer-contact">#arrayToList(items, "")#</ul>' : "";
    }

    public string function scPhone(struct attrs = {}, string content = "") {
        var phone = trim(setting("phone"));
        return len(phone) ? '<a href="#tel()#">#e(phone)#</a>' : "";
    }

    public string function scEmail(struct attrs = {}, string content = "") {
        var mail = trim(setting("email"));
        return len(mail) ? '<a href="mailto:#attr(mail)#">#e(mail)#</a>' : "";
    }

    public string function scAddress(struct attrs = {}, string content = "") { return lines(setting("address")); }

    public string function scHours(struct attrs = {}, string content = "") { return lines(setting("hours")); }

    public string function scAreas(struct attrs = {}, string content = "") {
        var out = [];
        for (var a in listToArray(setting("areas"), ",")) if (len(trim(a))) arrayAppend(out, '<li>#e(trim(a))#</li>');
        return arrayLen(out) ? '<ul class="area-list">#arrayToList(out, "")#</ul>' : "";
    }

    public string function scIcon(struct attrs = {}, string content = "") { return icon(arguments.attrs.name ?: ""); }

    // ---------------------------------------------------------------- helpers

    /** project, testimonial (a post in the reviews category, or a testimonial), article, or the type. */
    public string function kindOf(required struct post) {
        if (arguments.post.type == "portfolio") return "project";
        if (arguments.post.type == "testimonial") return "testimonial";
        if (arguments.post.type != "post") return arguments.post.type;
        var slug = trim(setting("feedbackCategory"));
        if (len(slug)) for (var t in variables.app.content.termsOf(arguments.post.id, "category")) if (t.slug == slug) return "testimonial";
        return "article";
    }

    public string function icon(required string name) {
        var paths = {
            mail: "M2 5h20v14H2V5zm2 2v.5l8 5 8-5V7H4zm16 2.8-8 5-8-5V17h16V9.8z",
            phone: "M6.6 10.8a15.1 15.1 0 0 0 6.6 6.6l2.2-2.2c.3-.3.7-.4 1-.2 1.1.4 2.3.6 3.6.6.6 0 1 .4 1 1V20c0 .6-.4 1-1 1A17 17 0 0 1 3 4c0-.6.4-1 1-1h3.5c.6 0 1 .4 1 1 0 1.3.2 2.5.6 3.6.1.3 0 .7-.2 1l-2.3 2.2z",
            clock: "M12 2a10 10 0 1 1 0 20 10 10 0 0 1 0-20zm0 2a8 8 0 1 0 0 16 8 8 0 0 0 0-16zm1 3v4.6l3.5 2-1 1.7L11 12.7V7h2z",
            pin: "M12 2a7 7 0 0 1 7 7c0 5.2-7 13-7 13S5 14.2 5 9a7 7 0 0 1 7-7zm0 4.5a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5z",
            arrow: "M13.2 5.3 20 12l-6.8 6.7-1.4-1.4 4.3-4.3H4v-2h12.1l-4.3-4.3 1.4-1.4z",
            quote: "M6 17h3l2-4V7H5v6h3zm8 0h3l2-4V7h-6v6h3z",
            search: "M10 2a8 8 0 0 1 6.3 12.9l5.4 5.4-1.4 1.4-5.4-5.4A8 8 0 1 1 10 2zm0 2a6 6 0 1 0 0 12 6 6 0 0 0 0-12z"
        };
        var strokes = {
            chevron: ["0 0 12 12", "M2 4.5 6 8l4-3.5"],
            prev: ["0 0 24 24", "M15 5l-7 7 7 7"],
            next: ["0 0 24 24", "M9 5l7 7-7 7"],
            close: ["0 0 24 24", "M6 6l12 12M18 6 6 18"]
        };
        var n = lCase(arguments.name);
        if (structKeyExists(strokes, n)) return '<svg viewBox="#strokes[n][1]#" aria-hidden="true" focusable="false"><path d="#strokes[n][2]#"/></svg>';
        if (structKeyExists(paths, n)) return '<svg viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="#paths[n]#"/></svg>';
        return "";
    }

    /** tel: link for the phone setting. */
    public string function tel() { return "tel:" & reReplace(setting("phone"), "[^0-9+]", "", "all"); }

    /** A setting's link as an attribute: site paths through the router, full addresses as they are. */
    public string function href(any value = "") {
        var u = trim(arguments.value);
        if (!len(u) || reFindNoCase("^\s*(javascript|data|vbscript):", u)) return "##";
        if (reFindNoCase("^(https?:|mailto:|tel:|##)", u)) return attr(u);
        return attr(variables.app.router.link(u));
    }

    /** Text with its lines kept (escaped, <br> between lines). */
    public string function lines(any text = "") {
        var out = [];
        for (var l in listToArray(trim(arguments.text), chr(10))) if (len(trim(l))) arrayAppend(out, e(trim(l)));
        return arrayToList(out, "<br>");
    }

    private string function e(any text = "") { return variables.app.util.e(arguments.text); }
    private string function attr(any text = "") { return variables.app.util.attr(arguments.text); }

}
