/** Stands in for the database before the site has one, so settings fall back to their defaults. */
component {

    public array function rows() { return []; }

    public any function scalar(string sql = "", any params = {}, any fallback = "") { return arguments.fallback; }

    public void function query() {
        throw(type = "DotCFPress.NoDatabase", message = "The site has no database yet");
    }

}
