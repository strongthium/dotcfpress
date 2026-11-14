/**
 * Codes from an authenticator app (RFC 6238, as Google Authenticator, Microsoft Authenticator, 1Password, Authy and
 * others make them): a shared secret, the time in 30-second steps, HMAC-SHA1, six digits.
 *
 *   var totp = new core.Totp();
 *   var secret = totp.newSecret();                        // base32, shown to the person once (and as a QR code)
 *   totp.uri(secret, "admin", "My site");                 // otpauth://totp/… for the QR code
 *   totp.check(secret, "123456", lastStep);               // the step it matched (> lastStep), or 0
 */
component {

    variables.alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";

    /** A new secret: 20 random bytes (160 bits, as RFC 4226 advises) in base32. */
    public string function newSecret() {
        return toBase32(left(lCase(hash(createUUID() & generateSecretKey("AES") & getTickCount(), "SHA-256")), 40));
    }

    /** The address an authenticator app reads from the QR code. */
    public string function uri(required string secret, required string account, required string issuer) {
        var label = encodeForURL(arguments.issuer) & ":" & encodeForURL(arguments.account);
        return "otpauth://totp/" & label & "?secret=" & arguments.secret & "&issuer=" & encodeForURL(arguments.issuer)
            & "&algorithm=SHA1&digits=6&period=30";
    }

    /** The current 30-second step. */
    public numeric function step(numeric offset = 0) {
        var seconds = dateDiff("s", createDateTime(1970, 1, 1, 0, 0, 0), dateConvert("local2utc", now()));
        return int(seconds / 30) + arguments.offset;
    }

    /** The code for a step. */
    public string function codeAt(required string secret, required numeric counter, numeric digits = 6) {
        var key = binaryDecode(fromBase32(arguments.secret), "hex");
        var msg = binaryDecode(right(repeatString("0", 16) & formatBaseN(arguments.counter, 16), 16), "hex");
        var h = hmac(msg, key, "HMACSHA1");
        var offset = inputBaseN(right(h, 1), 16);
        var part = mid(h, offset * 2 + 1, 8);
        // The 31 low bits of those four bytes (the top bit is dropped, so the number is never negative).
        var number = bitAnd(inputBaseN(left(part, 1), 16), 7) * 268435456 + inputBaseN(mid(part, 2, 7), 16);
        var modulo = 10 ^ arguments.digits;
        return right(repeatString("0", arguments.digits) & int(number mod modulo), arguments.digits);
    }

    /**
     * The step a code belongs to, allowing a step either side for clocks that drift; 0 when it is wrong or its step is
     * not after lastStep (a code works once).
     */
    public numeric function check(required string secret, required string code, numeric lastStep = 0) {
        var c = reReplace(arguments.code, "\D", "", "all");
        if (len(c) != 6 || !len(arguments.secret)) return 0;
        var now = step();
        for (var s = now - 1; s <= now + 1; s++) {
            if (s > arguments.lastStep && codeAt(arguments.secret, s) == c) return s;
        }
        return 0;
    }

    // ---------------------------------------------------------------- base32 (RFC 4648, no padding)

    public string function toBase32(required string hex) {
        var bits = "";
        for (var i = 1; i <= len(arguments.hex); i++) bits &= right("000" & formatBaseN(inputBaseN(mid(arguments.hex, i, 1), 16), 2), 4);
        while (len(bits) mod 5) bits &= "0";
        var out = "";
        for (var j = 1; j <= len(bits); j += 5) out &= mid(variables.alphabet, inputBaseN(mid(bits, j, 5), 2) + 1, 1);
        return out;
    }

    public string function fromBase32(required string text) {
        var s = uCase(reReplace(arguments.text, "[\s=-]", "", "all"));
        var bits = "";
        for (var i = 1; i <= len(s); i++) {
            var v = find(mid(s, i, 1), variables.alphabet);
            if (!v) throw(type = "DotCFPress.Invalid", message = "That key has a character a key can't have");
            bits &= right("0000" & formatBaseN(v - 1, 2), 5);
        }
        var out = "";
        for (var j = 1; j + 7 <= len(bits); j += 8) out &= right("0" & formatBaseN(inputBaseN(mid(bits, j, 8), 2), 16), 2);
        return out;
    }

}
