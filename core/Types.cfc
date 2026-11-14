/**
 * Content types and taxonomies. Built in: posts and pages (with categories and tags), portfolio projects (with
 * portfolio categories, a gallery, custom fields and a layout) and testimonials (with their categories). Themes and
 * plugins add their own in register() or the init action: app.types.registerType("event", {...}).
 *
 * A type: label, singular, public (has its own pages), base (the first part of its addresses: /portfolio-item/slug/),
 * archive (a listing at /base/), taxonomies, supports (editor, excerpt, featured, seo, builder, formats, gallery,
 * fields, layout, testimonial, parent, order, template), icon. A taxonomy: label, singular, types, base, hierarchical,
 * public.
 */
component {

    public any function init(required any app) {
        variables.app = arguments.app;
        var o = arguments.app.options;
        variables.types = [:];
        variables.taxonomies = [:];
        registerType("post", { label: "Posts", singular: "Post", public: true, base: "", taxonomies: ["category", "tag"],
            supports: "editor,excerpt,featured,seo,builder,formats" });
        registerType("page", { label: "Pages", singular: "Page", public: true, base: "", taxonomies: [],
            supports: "editor,excerpt,featured,seo,builder,parent,order,template" });
        registerType("portfolio", { label: "Portfolio", singular: "Project", public: true, archive: true,
            base: o.get("permalinks.portfolioBase", "portfolio-item"), taxonomies: ["portfolio-category", "portfolio-tag"],
            supports: "editor,excerpt,featured,seo,builder,gallery,fields,layout,order" });
        registerType("testimonial", { label: "Testimonials", singular: "Testimonial", public: false, base: "", taxonomies: ["testimonial-category"],
            supports: "editor,featured,testimonial,order" });
        registerTaxonomy("category", { label: "Categories", singular: "Category", types: ["post"], base: "category", hierarchical: true });
        registerTaxonomy("tag", { label: "Tags", singular: "Tag", types: ["post"], base: "tag", hierarchical: false });
        registerTaxonomy("portfolio-category", { label: "Portfolio categories", singular: "Portfolio category", types: ["portfolio"],
            base: o.get("permalinks.portfolioCategoryBase", "portfolio-category"), hierarchical: true });
        registerTaxonomy("portfolio-tag", { label: "Portfolio tags", singular: "Portfolio tag", types: ["portfolio"],
            base: o.get("permalinks.portfolioTagBase", "portfolio-tag"), hierarchical: false });
        registerTaxonomy("testimonial-category", { label: "Testimonial categories", singular: "Testimonial category", types: ["testimonial"],
            base: "", hierarchical: false, public: false });
        return this;
    }

    public void function registerType(required string key, required struct def) {
        var d = { key: lCase(arguments.key), label: arguments.key, singular: arguments.key, public: true, archive: false, base: arguments.key,
                  taxonomies: [], supports: "editor,featured,seo" };
        structAppend(d, arguments.def, true);
        d.base = lCase(reReplace(d.base, "[^A-Za-z0-9_-]", "", "all"));
        variables.types[d.key] = d;
    }

    public void function registerTaxonomy(required string key, required struct def) {
        var d = { key: lCase(arguments.key), label: arguments.key, singular: arguments.key, types: [], base: arguments.key, hierarchical: false, public: true };
        structAppend(d, arguments.def, true);
        d.base = lCase(reReplace(d.base, "[^A-Za-z0-9_-]", "", "all"));
        if (!len(d.base)) d.public = false;
        variables.taxonomies[d.key] = d;
    }

    /** Every type, in the order they were registered. */
    public array function list() {
        var out = [];
        for (var k in variables.types) arrayAppend(out, variables.types[k]);
        return out;
    }

    public boolean function exists(required string key) { return structKeyExists(variables.types, lCase(arguments.key)); }

    public struct function get(required string key) {
        return structKeyExists(variables.types, lCase(arguments.key)) ? variables.types[lCase(arguments.key)] : variables.types.post;
    }

    public boolean function supports(required string type, required string feature) {
        return listFindNoCase(get(arguments.type).supports, arguments.feature) > 0;
    }

    /** The keys of the types with pages of their own (what search and sitemaps cover). */
    public array function publicKeys() {
        var out = [];
        for (var k in variables.types) if (variables.types[k].public) arrayAppend(out, k);
        return out;
    }

    /** Types other than posts and pages (the administration lists each on its own). */
    public array function custom() {
        return arrayFilter(list(), function(t) { return t.key != "post" && t.key != "page"; });
    }

    /** The public custom type whose addresses start with base, or {}. */
    public struct function byBase(required string base) {
        for (var k in variables.types) {
            var t = variables.types[k];
            if (t.public && len(t.base) && t.key != "post" && t.key != "page" && t.base == lCase(arguments.base)) return t;
        }
        return {};
    }

    public array function taxonomyList() {
        var out = [];
        for (var k in variables.taxonomies) arrayAppend(out, variables.taxonomies[k]);
        return out;
    }

    public boolean function taxonomyExists(required string key) { return structKeyExists(variables.taxonomies, lCase(arguments.key)); }

    public struct function taxonomy(required string key) {
        return structKeyExists(variables.taxonomies, lCase(arguments.key)) ? variables.taxonomies[lCase(arguments.key)] : variables.taxonomies.category;
    }

    /** The public taxonomy whose archive addresses start with base, or {}. */
    public struct function taxonomyByBase(required string base) {
        for (var k in variables.taxonomies) {
            var t = variables.taxonomies[k];
            if (t.public && t.base == lCase(arguments.base)) return t;
        }
        return {};
    }

}
