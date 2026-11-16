/**
 * The site's database, as DotCF set it up: the site's default database (Sites, the site, Databases). DotCFPress
 * never names a datasource; it works on SQLite and on MySQL/MariaDB, the two DotCF supports.
 * Tables are named with the prefix (dp_ by default), and dates are stored as yyyy-mm-dd HH:nn:ss text so they sort
 * and compare the same everywhere.
 */
component {

    variables.schemaVersion = 5;

    public any function init(string prefix = "dp_") {
        variables.prefix = arguments.prefix;
        variables.dialect = detect();
        variables.util = new core.Util();
        return this;
    }

    public string function getDialect() { return variables.dialect; }

    public string function t(required string name) { return variables.prefix & arguments.name; }

    // ---------------------------------------------------------------- queries

    public query function query(required string sql, any params = {}, struct options = {}) {
        // Anything but a read changes what the request's cache holds.
        if (!reFindNoCase("^\s*(SELECT|WITH)\b", arguments.sql)) forgetCache();
        return queryExecute(expand(arguments.sql), arguments.params, arguments.options);
    }

    public array function rows(required string sql, any params = {}, struct options = {}) {
        return variables.util.rows(query(arguments.sql, arguments.params, arguments.options));
    }

    /**
     * Rows already read in this request, by kind ("posts", "media", "terms:category"): a page asks for the same post, image
     * or category many times (menus, links, listings), and a struct here answers without a query. Lives for one request
     * only, and any write through this component empties it, so it never shows something older than the database.
     */
    public struct function cache(required string kind) {
        if (!structKeyExists(request, "dpRowCache")) request.dpRowCache = {};
        if (!structKeyExists(request.dpRowCache, arguments.kind)) request.dpRowCache[arguments.kind] = {};
        return request.dpRowCache[arguments.kind];
    }

    public void function forgetCache() { structDelete(request, "dpRowCache"); }

    public any function row(required string sql, any params = {}) {
        var r = rows(arguments.sql, arguments.params, { maxrows: 1 });
        return arrayLen(r) ? r[1] : javacast("null", "");
    }

    public any function scalar(required string sql, any params = {}, any fallback = "") {
        var q = query(arguments.sql, arguments.params, { maxrows: 1 });
        if (!q.recordCount) return arguments.fallback;
        var v = q[listFirst(q.columnList)][1];
        return isNull(local.v) ? arguments.fallback : v;
    }

    /** Inserts a row and returns its new id. */
    public numeric function insert(required string table, required struct data) {
        var cols = [];
        var marks = [];
        var params = {};
        for (var k in arguments.data) {
            arrayAppend(cols, lCase(k));
            arrayAppend(marks, ":" & lCase(k));
            params[lCase(k)] = param(arguments.data[k]);
        }
        var result = {};
        forgetCache();
        queryExecute("INSERT INTO #t(arguments.table)# (#arrayToList(cols)#) VALUES (#arrayToList(marks)#)", params, { result: "result" });
        return val(result.generatedKey ?: 0);
    }

    public void function update(required string table, required numeric id, required struct data) {
        if (structIsEmpty(arguments.data)) return;
        var sets = [];
        var params = { id: { value: arguments.id, cfsqltype: "integer" } };
        for (var k in arguments.data) {
            arrayAppend(sets, lCase(k) & " = :" & lCase(k));
            params[lCase(k)] = param(arguments.data[k]);
        }
        forgetCache();
        queryExecute("UPDATE #t(arguments.table)# SET #arrayToList(sets)# WHERE id = :id", params);
    }

    public void function delete(required string table, required numeric id) {
        forgetCache();
        queryExecute("DELETE FROM #t(arguments.table)# WHERE id = :id", { id: { value: arguments.id, cfsqltype: "integer" } });
    }

    /**
     * Runs work() as one transaction: many writes then cost one commit instead of one each (an import, a post with its
     * categories). An error rolls all of it back. Inside another atomic() it simply joins that one.
     */
    public any function atomic(required any work) {
        if (request.dpInTransaction ?: false) return arguments.work();
        var result = "";
        request.dpInTransaction = true;
        try {
            transaction {
                result = arguments.work();
            }
        } finally {
            request.dpInTransaction = false;
        }
        return isNull(local.result) ? "" : result;
    }

    /** {table} in SQL becomes the prefixed table name. */
    public string function expand(required string sql) {
        return reReplace(arguments.sql, "\{([a-z_]+)\}", variables.prefix & "\1", "all");
    }

    private any function param(any value) {
        if (isNull(arguments.value)) return { value: "", null: true };
        if (isStruct(arguments.value) || isArray(arguments.value)) return { value: serializeJSON(arguments.value), cfsqltype: "longvarchar" };
        // Whole numbers go as numbers (ids, counts, flags); everything else as text, so "007" or "Yes" stay as written.
        return { value: arguments.value, cfsqltype: reFind("^-?(0|[1-9][0-9]{0,14})$", arguments.value) ? "bigint" : "longvarchar" };
    }

    // ---------------------------------------------------------------- schema

    public boolean function isInstalled() {
        try {
            queryExecute("SELECT COUNT(*) AS n FROM #t("options")#");
            return true;
        } catch (database e) {
            return false;
        }
    }

    public numeric function installedVersion() {
        try {
            var v = scalar("SELECT value FROM {options} WHERE name = 'db_version'");
            return val(replace(v, """", "", "all"));
        } catch (database e) {
            return 0;
        }
    }

    /** Creates what is missing; safe to run again. */
    public void function install() {
        forgetCache();
        if (variables.dialect == "sqlite") {
            // Write-ahead logging: pages keep reading while something writes (an import, a form entry), and each commit is
            // one append instead of a rollback journal created, synced and deleted. The setting stays with the file.
            try { queryExecute("PRAGMA journal_mode=WAL"); } catch (any e) {}
        }
        // Version 4: post_terms gets its primary key (made before the tables, so the new layout is the one created).
        rebuildPostTerms();
        var my = variables.dialect == "mysql";
        var statements = schema();
        // Tables first, then the columns later versions added to tables made before, then the indexes (which may use them).
        for (var s in statements) if (isSimpleValue(s) && left(s, 13) == "CREATE TABLE ") runSchema(s);
        // Version 2: the page builder's layout of a post.
        addColumn("posts", "blocks", my ? "LONGTEXT NULL" : "TEXT");
        // Version 3: fields of content types (a project's gallery and details, a post's format, a testimonial's author).
        addColumn("posts", "meta", my ? "LONGTEXT NULL" : "TEXT");
        // Version 5: sign-in by user name (email optional), two-step sign-in, and each post's SEO score for the dashboard.
        addColumn("users", "username", my ? "VARCHAR(60) NOT NULL DEFAULT ''" : "TEXT NOT NULL DEFAULT ''");
        addColumn("users", "totp_secret", my ? "VARCHAR(255) NOT NULL DEFAULT ''" : "TEXT NOT NULL DEFAULT ''");
        addColumn("users", "totp_enabled", my ? "INT NOT NULL DEFAULT 0" : "INTEGER NOT NULL DEFAULT 0");
        addColumn("users", "totp_last", my ? "BIGINT NOT NULL DEFAULT 0" : "INTEGER NOT NULL DEFAULT 0");
        addColumn("users", "recovery_codes", my ? "LONGTEXT NULL" : "TEXT");
        addColumn("posts", "seo_score", my ? "INT NOT NULL DEFAULT -1" : "INTEGER NOT NULL DEFAULT -1");
        for (var s2 in statements) if (!isSimpleValue(s2) || left(s2, 13) != "CREATE TABLE ") runSchema(s2);
        fillUsernames();
        optimize();
        var version = { value: serializeJSON(variables.schemaVersion), cfsqltype: "longvarchar" };
        if (scalar("SELECT COUNT(*) FROM {options} WHERE name = 'db_version'", {}, 0) > 0)
            query("UPDATE {options} SET value = :v WHERE name = 'db_version'", { v: version });
        else
            query("INSERT INTO {options} (name, value) VALUES ('db_version', :v)", { v: version });
    }

    public numeric function getSchemaVersion() { return variables.schemaVersion; }

    /** People added before version 5 signed in with their email: their user name is its first part (made unique). */
    private void function fillUsernames() {
        var taken = {};
        for (var r in rows("SELECT username FROM {users} WHERE username <> ''")) taken[lCase(r.username)] = true;
        for (var u in rows("SELECT id, email, slug FROM {users} WHERE username = '' ORDER BY id")) {
            var base = lCase(reReplace(listFirst(len(u.email) ? u.email : u.slug, "@"), "[^A-Za-z0-9._-]", "", "all"));
            if (len(base) < 3) base = "user" & u.id;
            var candidate = left(base, 50);
            var n = 1;
            while (structKeyExists(taken, candidate)) { n++; candidate = left(base, 50) & n; }
            taken[candidate] = true;
            update("users", u.id, { username: candidate });
        }
    }

    /** Refreshes the statistics the database plans queries with (after an import or many changes). Cheap when nothing changed. */
    public void function optimize() {
        try {
            if (variables.dialect == "sqlite") queryExecute("PRAGMA optimize");
            else queryExecute("ANALYZE TABLE #t('posts')#, #t('post_terms')#, #t('terms')#, #t('media')#, #t('redirects')#");
        } catch (any e) {}
    }

    /**
     * Tables made before version 4 held post_terms without a primary key: a heap the database searched through two
     * single-column indexes, which let the same pair in twice. The rebuilt table is keyed (post_id, term_id), so a
     * post's terms are read straight from the key (clustered on MySQL, WITHOUT ROWID on SQLite), and (term_id,
     * post_id) answers the posts of a category from the index alone.
     */
    private void function rebuildPostTerms() {
        var name = t("post_terms");
        var keyed = true;
        try {
            if (variables.dialect == "sqlite") {
                var q = queryExecute("SELECT sql FROM sqlite_master WHERE type = 'table' AND name = :n", { n: name });
                if (!q.recordCount) return;
                keyed = findNoCase("PRIMARY KEY", q.sql[1]) > 0;
            } else {
                if (!queryExecute("SHOW TABLES LIKE '#name#'").recordCount) return;
                keyed = queryExecute("SHOW KEYS FROM #name# WHERE Key_name = 'PRIMARY'").recordCount > 0;
            }
        } catch (database e) {
            return;
        }
        if (keyed) return;
        var my = variables.dialect == "mysql";
        var fresh = name & "_v4";
        try { queryExecute("DROP TABLE #fresh#"); } catch (database e) {}
        queryExecute(my
            ? "CREATE TABLE #fresh# (post_id INT UNSIGNED NOT NULL DEFAULT 0, term_id INT UNSIGNED NOT NULL DEFAULT 0, PRIMARY KEY (post_id, term_id)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci"
            : "CREATE TABLE #fresh# (post_id INTEGER NOT NULL DEFAULT 0, term_id INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (post_id, term_id)) WITHOUT ROWID");
        queryExecute("INSERT INTO #fresh# (post_id, term_id) SELECT DISTINCT post_id, term_id FROM #name#");
        queryExecute("DROP TABLE #name#");
        queryExecute(my ? "RENAME TABLE #fresh# TO #name#" : "ALTER TABLE #fresh# RENAME TO #name#");
    }

    /** Adds a column to a table made by an older version (CREATE TABLE IF NOT EXISTS leaves those as they were). */
    private void function addColumn(required string table, required string column, required string definition) {
        try {
            queryExecute("SELECT #arguments.column# FROM #t(arguments.table)# WHERE 1 = 0");
        } catch (database e) {
            queryExecute("ALTER TABLE #t(arguments.table)# ADD COLUMN #arguments.column# #arguments.definition#");
        }
    }

    private array function schema() {
        var my = variables.dialect == "mysql";
        var id = my ? "INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY" : "INTEGER PRIMARY KEY AUTOINCREMENT";
        var ref = my ? "INT UNSIGNED NOT NULL DEFAULT 0" : "INTEGER NOT NULL DEFAULT 0";
        var num = my ? "INT NOT NULL DEFAULT 0" : "INTEGER NOT NULL DEFAULT 0";
        var bigNum = my ? "BIGINT NOT NULL DEFAULT 0" : "INTEGER NOT NULL DEFAULT 0";
        // -1: not scored yet.
        var score = my ? "INT NOT NULL DEFAULT -1" : "INTEGER NOT NULL DEFAULT -1";
        var big = my ? "LONGTEXT" : "TEXT";
        var str = function(n) { return my ? "VARCHAR(#n#) NOT NULL DEFAULT ''" : "TEXT NOT NULL DEFAULT ''"; };
        var dt = my ? "VARCHAR(19) NOT NULL DEFAULT ''" : "TEXT NOT NULL DEFAULT ''";
        var tail = my ? " ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci" : "";

        var tables = [
            { name: "options", columns: [
                "name #my ? 'VARCHAR(191) NOT NULL PRIMARY KEY' : 'TEXT NOT NULL PRIMARY KEY'#",
                "value #big#"
            ], indexes: [] },
            { name: "users", columns: [
                "id #id#", "email #str(191)#", "name #str(191)#", "slug #str(191)#", "password_hash #str(255)#",
                "role #str(20)#", "bio #big#", "created_at #dt#", "last_login #dt#",
                "username #str(60)#", "totp_secret #str(255)#", "totp_enabled #num#", "totp_last #bigNum#", "recovery_codes #big#"
            ], indexes: [["email"], ["slug"], ["username"]] },
            { name: "posts", columns: [
                "id #id#", "type #str(20)#", "status #str(20)#", "slug #str(191)#", "title #str(500)#",
                "content #big#", "excerpt #big#", "author_id #ref#", "parent_id #ref#", "menu_order #num#",
                "template #str(100)#", "featured_media_id #ref#",
                "seo_title #str(300)#", "seo_description #str(500)#", "focus_keyword #str(191)#", "canonical #str(500)#", "noindex #num#",
                "word_count #num#", "reading_minutes #num#", "reading_level #str(40)#", "reading_grade #str(10)#",
                "analysis #big#", "blocks #big#", "meta #big#", "published_at #dt#", "created_at #dt#", "updated_at #dt#", "seo_score #score#"
            ], indexes: [["type", "status", "published_at"], ["slug"], ["parent_id"]] },
            { name: "terms", columns: [
                "id #id#", "taxonomy #str(32)#", "name #str(191)#", "slug #str(191)#", "description #big#", "parent_id #ref#"
            ], indexes: [["taxonomy", "slug"]] },
            { name: "post_terms", columns: [
                "post_id #ref#", "term_id #ref#", "PRIMARY KEY (post_id, term_id)"
            ], indexes: [["term_id", "post_id"]], withoutRowid: true },
            { name: "media", columns: [
                "id #id#", "file #str(500)#", "original_name #str(255)#", "mime #str(100)#", "format #str(10)#",
                "width #num#", "height #num#", "bytes #num#", "source_bytes #num#",
                "title #str(300)#", "alt #str(500)#", "caption #big#", "description #big#", "tags #big#",
                "described_by #str(20)#", "variants #big#", "uploader_id #ref#", "created_at #dt#"
            ], indexes: [["created_at"]] },
            { name: "forms", columns: [
                "id #id#", "slug #str(191)#", "title #str(300)#", "fields #big#", "settings #big#", "created_at #dt#", "updated_at #dt#"
            ], indexes: [["slug"]] },
            { name: "form_entries", columns: [
                "id #id#", "form_id #ref#", "data #big#", "ip #str(64)#", "user_agent #str(500)#", "page #str(500)#",
                "status #str(20)#", "created_at #dt#"
            ], indexes: [["form_id", "created_at"]] },
            { name: "redirects", columns: [
                "id #id#", "from_path #str(500)#", "to_path #str(500)#", "code #num#", "hits #num#", "created_at #dt#"
            ], indexes: [["from_path"], ["to_path"]] }
        ];
        // Indexes are numbered in order: add new ones at the end of a table's list so existing names stay what they are.
        // Long text columns are indexed by their first 191 characters on MySQL (enough to tell addresses apart).
        var prefixed = { from_path: 191, to_path: 191 };

        var out = [];
        for (var table in tables) {
            arrayAppend(out, "CREATE TABLE IF NOT EXISTS #t(table.name)# (#arrayToList(table.columns, ', ')#)"
                & (my ? tail : ((table.withoutRowid ?: false) ? " WITHOUT ROWID" : "")));
            var i = 0;
            for (var idx in table.indexes) {
                i++;
                if (!my) {
                    arrayAppend(out, "CREATE INDEX IF NOT EXISTS ix_#t(table.name)#_#i# ON #t(table.name)# (#arrayToList(idx)#)");
                    continue;
                }
                // MySQL has no CREATE INDEX IF NOT EXISTS: add the ones a table made by an older version lacks.
                var keyName = "ix_#table.name#_#i#";
                var cols = arrayMap(idx, function(c) { return structKeyExists(prefixed, c) ? c & "(" & prefixed[c] & ")" : c; });
                arrayAppend(out, { table: t(table.name), key: keyName, sql: "ALTER TABLE #t(table.name)# ADD KEY #keyName# (#arrayToList(cols)#)" });
            }
        }
        return out;
    }

    /** Runs a schema statement; {table, key, sql} adds a MySQL index unless the table has it. */
    private void function runSchema(required any statement) {
        if (isSimpleValue(arguments.statement)) { queryExecute(arguments.statement); return; }
        var s = arguments.statement;
        if (!queryExecute("SHOW INDEX FROM #s.table# WHERE Key_name = '#s.key#'").recordCount) queryExecute(s.sql);
    }

    // ---------------------------------------------------------------- dialect

    private string function detect() {
        var info = "";
        try {
            cfdbinfo(type = "version", name = "local.info");
        } catch (any e) {
            throw(type = "DotCFPress.NoDatabase",
                message = "The site has no database",
                detail = "In the DotCF administrator, give the site a database (Sites, the site, Databases: tick one and make it the default database). #e.message#");
        }
        var product = lCase(info.DATABASE_PRODUCTNAME ?: "");
        if (find("sqlite", product)) return "sqlite";
        if (find("mysql", product) || find("maria", product)) return "mysql";
        throw(type = "DotCFPress.UnsupportedDatabase", message = "DotCFPress runs on SQLite or MySQL/MariaDB, not on #product#");
    }

}
