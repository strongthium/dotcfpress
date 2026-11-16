/**
 * People who can sign in to /dp-admin/. They sign in with a user name (or their email, when they gave one) and a
 * password, and may add two-step sign-in: a code from an authenticator app, or one of ten recovery codes.
 * Roles: admin (everything), editor (all content, media, forms), author (their own posts and media). Failed sign-ins
 * (passwords and codes) are counted per address and lock it out for a while.
 */
component {

    variables.publicColumns = "id, username, email, name, slug, role, bio, created_at, last_login, totp_enabled";

    public any function init(required any app) {
        variables.app = arguments.app;
        variables.totp = new core.Totp();
        return this;
    }

    public numeric function count() {
        return val(variables.app.db.scalar("SELECT COUNT(*) FROM {users}", {}, 0));
    }

    public any function get(required numeric id) {
        if (arguments.id <= 0) return javacast("null", "");
        return variables.app.db.row("SELECT #variables.publicColumns# FROM {users} WHERE id = :id", { id: { value: arguments.id, cfsqltype: "integer" } });
    }

    public any function getBySlug(required string slug) {
        return variables.app.db.row("SELECT id, username, email, name, slug, role, bio, created_at FROM {users} WHERE slug = :s", { s: lCase(arguments.slug) });
    }

    public array function list() {
        return variables.app.db.rows("SELECT #variables.publicColumns# FROM {users} ORDER BY name");
    }

    /** A user name as stored: lower case letters, digits, dots, dashes and underscores. */
    public string function normalizeUsername(required string value) {
        return lCase(trim(arguments.value));
    }

    public numeric function save(required struct input) {
        var util = variables.app.util;
        var db = variables.app.db;
        var id = val(arguments.input.id ?: 0);
        var existing = id ? get(id) : javacast("null", "");
        var username = normalizeUsername(arguments.input.username ?: (isNull(local.existing) ? "" : existing.username));
        var email = lCase(trim(arguments.input.email ?: ""));
        var name = trim(arguments.input.name ?: "");
        if (!reFind("^[a-z0-9][a-z0-9._-]{2,59}$", username))
            throw(type = "DotCFPress.Invalid", message = "Choose a user name of 3 to 60 letters, digits, dots, dashes or underscores");
        if (db.scalar("SELECT COUNT(*) FROM {users} WHERE username = :u AND id <> :id", { u: username, id: { value: id, cfsqltype: "integer" } }, 0) > 0)
            throw(type = "DotCFPress.Invalid", message = "Someone already uses that user name");
        // Email is optional: it is only where mail for this person goes (tests, notices), and a second way to sign in.
        if (len(email)) {
            if (!isValid("email", email)) throw(type = "DotCFPress.Invalid", message = "Enter a valid email address, or leave it empty");
            if (db.scalar("SELECT COUNT(*) FROM {users} WHERE email = :e AND id <> :id", { e: email, id: { value: id, cfsqltype: "integer" } }, 0) > 0)
                throw(type = "DotCFPress.Invalid", message = "Someone already uses that email address");
        }
        if (!len(name)) name = isNull(local.existing) || !len(existing.name) ? username : existing.name;
        var data = { username: username, email: email, name: name, bio: arguments.input.bio ?: (isNull(local.existing) ? "" : existing.bio) };
        if (structKeyExists(arguments.input, "role") || isNull(local.existing))
            data.role = listFind("admin,editor,author", arguments.input.role ?: "") ? arguments.input.role : "author";
        if (isNull(local.existing) || name != existing.name) {
            var slug = util.slugify(name);
            if (!len(slug)) slug = util.slugify(username);
            var candidate = slug;
            var n = 1;
            while (db.scalar("SELECT COUNT(*) FROM {users} WHERE slug = :s AND id <> :id", { s: candidate, id: { value: id, cfsqltype: "integer" } }, 0) > 0) {
                n++;
                candidate = slug & "-" & n;
            }
            data.slug = candidate;
        }
        if (len(arguments.input.password ?: "")) {
            if (len(arguments.input.password) < 10) throw(type = "DotCFPress.Invalid", message = "Use a password of at least 10 characters");
            data.password_hash = util.hashPassword(arguments.input.password);
        } else if (id == 0) {
            throw(type = "DotCFPress.Invalid", message = "Choose a password");
        }
        if (id > 0) {
            db.update("users", id, data);
            return id;
        }
        data.created_at = util.dbDate();
        data.last_login = "";
        return db.insert("users", data);
    }

    public void function delete(required numeric id, required numeric reassignTo) {
        if (arguments.reassignTo > 0) {
            variables.app.db.query("UPDATE {posts} SET author_id = :to WHERE author_id = :id",
                { to: { value: arguments.reassignTo, cfsqltype: "integer" }, id: { value: arguments.id, cfsqltype: "integer" } });
        }
        variables.app.db.delete("users", arguments.id);
    }

    // ---------------------------------------------------------------- signing in

    /**
     * Checks a user name (or email) and password, counting failures per address: {ok, user, needsCode, message}.
     * With two-step sign-in on, ok is true but needsCode too: the person is not signed in until verifyCode() passes.
     */
    public struct function authenticate(required string login, required string password) {
        var ip = variables.app.util.clientIp();
        if (lockedOut()) return { ok: false, needsCode: false, message: lockMessage() };
        var who = lCase(trim(arguments.login));
        var row = variables.app.db.row("SELECT id, password_hash, totp_enabled FROM {users} WHERE username = :u OR (email <> '' AND email = :u)", { u: who });
        // The same work whether or not the name exists, so timing doesn't tell.
        var ok = variables.app.util.verifyPassword(arguments.password, isNull(local.row) ? "dp1$25000$00$00" : row.password_hash);
        if (isNull(local.row) || !ok) {
            failed();
            cflog(file = "dotcfpress", type = "warning", text = "Failed sign-in for #left(who, 100)# from #ip#");
            return { ok: false, needsCode: false, message: "That user name and password don't match." };
        }
        if (row.totp_enabled == 1) return { ok: true, needsCode: true, userId: row.id, message: "" };
        return { ok: true, needsCode: false, user: signedIn(row.id), message: "" };
    }

    /** The second step: a code from the app (each works once) or an unused recovery code. {ok, user, message}. */
    public struct function verifyCode(required numeric userId, required string code) {
        if (lockedOut()) return { ok: false, message: lockMessage() };
        var row = variables.app.db.row("SELECT id, totp_secret, totp_enabled, totp_last, recovery_codes FROM {users} WHERE id = :id",
            { id: { value: arguments.userId, cfsqltype: "integer" } });
        if (isNull(local.row) || row.totp_enabled != 1) return { ok: false, message: "Sign in again." };
        var c = trim(arguments.code);
        var step = variables.totp.check(revealSecret(row.totp_secret), c, val(row.totp_last));
        if (step > 0) {
            variables.app.db.update("users", row.id, { totp_last: step });
            return { ok: true, user: signedIn(row.id), message: "" };
        }
        // A recovery code: xxxxx-xxxxx, stored hashed, crossed off when used.
        var codes = variables.app.util.fromJson(row.recovery_codes ?: "", []);
        var h = hashRecovery(c);
        var at = isArray(codes) ? arrayFind(codes, h) : 0;
        if (at) {
            arrayDeleteAt(codes, at);
            variables.app.db.update("users", row.id, { recovery_codes: serializeJSON(codes) });
            cflog(file = "dotcfpress", type = "information", text = "User #row.id# signed in with a recovery code (#arrayLen(codes)# left)");
            return { ok: true, user: signedIn(row.id), recoveryLeft: arrayLen(codes), message: "" };
        }
        failed();
        return { ok: false, message: "That code isn't right. Codes change every 30 seconds; check your device's clock." };
    }

    // ---------------------------------------------------------------- two-step sign-in

    /** A new secret for setting up an app (not saved until confirmEnable). */
    public string function newTotpSecret() { return variables.totp.newSecret(); }

    public string function totpUri(required string secret, required struct user) {
        return variables.totp.uri(arguments.secret, arguments.user.username, variables.app.options.get("site.title", "DotCFPress"));
    }

    /** Turns two-step sign-in on once a code from the app proves it was set up; returns the recovery codes (shown once). */
    public array function enableTotp(required numeric userId, required string secret, required string code) {
        var step = variables.totp.check(arguments.secret, arguments.code, 0);
        if (!step) throw(type = "DotCFPress.Invalid", message = "That code doesn't match. Type the 6 digits the app shows now.");
        var codes = newRecoveryCodes();
        variables.app.db.update("users", arguments.userId, { totp_secret: hideSecret(arguments.secret), totp_enabled: 1, totp_last: step,
            recovery_codes: serializeJSON(arrayMap(codes, function(c) { return hashRecovery(c); })) });
        return codes;
    }

    public void function disableTotp(required numeric userId) {
        variables.app.db.update("users", arguments.userId, { totp_secret: "", totp_enabled: 0, totp_last: 0, recovery_codes: "[]" });
    }

    /** Ten new recovery codes (the old ones stop working); returns them to show once. */
    public array function renewRecoveryCodes(required numeric userId) {
        var codes = newRecoveryCodes();
        variables.app.db.update("users", arguments.userId, { recovery_codes: serializeJSON(arrayMap(codes, function(c) { return hashRecovery(c); })) });
        return codes;
    }

    public numeric function recoveryCodesLeft(required numeric userId) {
        var codes = variables.app.util.fromJson(variables.app.db.scalar("SELECT recovery_codes FROM {users} WHERE id = :id", { id: { value: arguments.userId, cfsqltype: "integer" } }, "[]"), []);
        return isArray(codes) ? arrayLen(codes) : 0;
    }

    /** Checks a password for someone already signed in (before turning two-step sign-in off). */
    public boolean function checkPassword(required numeric userId, required string password) {
        var h = variables.app.db.scalar("SELECT password_hash FROM {users} WHERE id = :id", { id: { value: arguments.userId, cfsqltype: "integer" } }, "");
        return len(h) && variables.app.util.verifyPassword(arguments.password, h);
    }

    public boolean function can(required struct user, required string action) {
        switch (arguments.user.role) {
            case "admin": return true;
            case "editor": return !listFind("settings,users,themes,plugins", arguments.action);
            default: return listFind("posts,media,profile,dashboard", arguments.action) > 0;
        }
    }

    // ---------------------------------------------------------------- helpers

    private struct function signedIn(required numeric id) {
        cacheRemove(lockKey());
        variables.app.db.update("users", arguments.id, { last_login: variables.app.util.dbDate() });
        return get(arguments.id);
    }

    private string function lockKey() { return "dp-login-" & hash(variables.app.util.clientIp()); }

    private boolean function lockedOut() {
        return (cacheGet(lockKey()) ?: 0) >= val(variables.app.options.get("security.loginAttempts", 5));
    }

    private string function lockMessage() {
        return "Too many failed sign-ins from your address. Try again in #val(variables.app.options.get('security.lockMinutes', 15))# minutes.";
    }

    private void function failed() {
        cachePut(lockKey(), (cacheGet(lockKey()) ?: 0) + 1, createTimeSpan(0, 0, val(variables.app.options.get("security.lockMinutes", 15)), 0));
    }

    private array function newRecoveryCodes() {
        var out = [];
        var chars = "abcdefghjkmnpqrstuvwxyz23456789";
        while (arrayLen(out) < 10) {
            var raw = variables.app.util.randomToken(10);
            var c = "";
            for (var i = 1; i <= 10; i++) c &= mid(chars, (inputBaseN(mid(raw, i * 2 - 1, 2), 16) mod len(chars)) + 1, 1);
            arrayAppend(out, left(c, 5) & "-" & right(c, 5));
        }
        return out;
    }

    private string function hashRecovery(required string code) {
        return hash(lCase(reReplace(arguments.code, "[^A-Za-z0-9]", "", "all")) & variables.app.options.get("system.secret", ""), "SHA-256");
    }

    // The app's secret is stored encrypted with the site's own secret (Options system.secret), so a copy of the
    // database alone doesn't give away the codes.
    private string function cryptKey() {
        return toBase64(binaryDecode(left(hash("totp|" & variables.app.options.get("system.secret", ""), "SHA-256"), 32), "hex"));
    }

    private string function hideSecret(required string secret) { return encrypt(arguments.secret, cryptKey(), "AES", "Base64"); }

    private string function revealSecret(required string stored) {
        if (!len(arguments.stored)) return "";
        try { return decrypt(arguments.stored, cryptKey(), "AES", "Base64"); } catch (any e) { return ""; }
    }

}
