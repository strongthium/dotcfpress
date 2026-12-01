/**
 * One connection to a language model, set once in Settings, AI and used by every AI feature (content analysis,
 * image descriptions and tags, SEO suggestions, the writer).
 *
 * Providers:
 *   anthropic   Claude, through the Messages API (api.anthropic.com/v1/messages)
 *   openai      OpenAI, through Chat Completions (api.openai.com/v1)
 *   compatible  any server with an OpenAI-style /chat/completions (base URL in the settings: a local model server,
 *               a gateway, another provider)
 *
 * text() returns the model's reply; json() returns a struct that follows the schema it was given; both take an
 * optional image (binary or base64 with its media type) for vision models.
 */
component {

    variables.anthropicVersion = "2026-10-21";
    variables.anthropicDefaultModel = "claude-opus-5-5";
    // Models that take server-side fallbacks: a request their safety classifiers decline is retried on another model.
    variables.fallbackModels = "claude-fable-5-2,claude-fable-5-1,claude-opus-5-5,claude-opus-5,claude-sonnet-5-5";
    variables.effortLevels = "low,medium,high,xhigh,max";

    public any function init(required any app) {
        variables.app = arguments.app;
        return this;
    }

    public struct function settings() {
        return variables.app.options.get("ai", {});
    }

    public boolean function isConfigured() {
        var s = settings();
        if ((s.provider ?: "none") == "none") return false;
        if (s.provider == "compatible") return len(trim(s.baseUrl ?: "")) && len(trim(s.model ?: ""));
        if (s.provider == "openai") return len(trim(s.apiKey ?: "")) && len(trim(s.model ?: ""));
        return len(trim(s.apiKey ?: "")) > 0;
    }

    public string function model(boolean vision = false) {
        var s = settings();
        var m = trim(arguments.vision && len(trim(s.visionModel ?: "")) ? s.visionModel : (s.model ?: ""));
        if (!len(m) && (s.provider ?: "") == "anthropic") m = variables.anthropicDefaultModel;
        return m;
    }

    /** The model's text reply. opts: maxTokens, image (binary or base64), mediaType, effort. */
    public string function text(required string system, required string prompt, struct opts = {}) {
        return call(arguments.system, arguments.prompt, arguments.opts, {}).text;
    }

    /** A struct following schema (a JSON Schema object with additionalProperties false). */
    public struct function json(required string system, required string prompt, required struct schema, struct opts = {}) {
        var reply = call(arguments.system, arguments.prompt, arguments.opts, arguments.schema);
        var parsed = parseJson(reply.text);
        if (!isStruct(parsed)) throw(type = "DotCFPress.AI", message = "The model's reply was not the JSON asked for", detail = left(reply.text, 500));
        return parsed;
    }

    /** A short request that proves the settings work: {ok, model, message}. */
    public struct function test() {
        try {
            var t = text("You check that a connection works.", "Reply with the single word: ready", { maxTokens: 64, effort: "low" });
            return { ok: true, model: model(), message: trim(t) };
        } catch (any e) {
            return { ok: false, model: model(), message: e.message & (len(e.detail ?: "") ? " " & e.detail : "") };
        }
    }

    // ---------------------------------------------------------------- Claude models

    /**
     * The Claude models the API key can use, from Anthropic's Models API (newest first), kept in the ai.models
     * option: [{id, name, created, context, output, vision, efforts: [levels], adaptive, structured}].
     * key: a key typed in the settings but not saved yet (else the saved one).
     */
    public array function fetchAnthropicModels(string key = "") {
        var s = settings();
        var apiKey = len(trim(arguments.key)) ? trim(arguments.key) : trim(s.apiKey ?: "");
        if (!len(apiKey)) throw(type = "DotCFPress.AI", message = "Enter the Anthropic API key first");
        var base = len(trim(s.baseUrl ?: "")) ? reReplace(trim(s.baseUrl), "/+$", "") : "https://api.anthropic.com";
        var items = [];
        var after = "";
        for (var page = 1; page <= 5; page++) {
            var data = getJson(base & "/v1/models?limit=100" & (len(after) ? "&after_id=" & encodeForURL(after) : ""),
                { "x-api-key": apiKey, "anthropic-version": variables.anthropicVersion });
            for (var m in data.data ?: []) arrayAppend(items, modelEntry(m));
            if (!(data.has_more ?: false) || !len(data.last_id ?: "")) break;
            after = data.last_id;
        }
        variables.app.options.set("ai.models", { fetchedAt: dateTimeFormat(now(), "yyyy-mm-dd'T'HH:nn:ss"), items: items });
        return items;
    }

    /** The saved list of Claude models (see fetchAnthropicModels); empty until it was loaded. */
    public array function anthropicModels() {
        var c = variables.app.options.get("ai.models", {});
        return isStruct(c) && isArray(c.items ?: "") ? c.items : [];
    }

    /** What the saved list says about one model, or an empty struct when it isn't listed. */
    public struct function modelInfo(required string id) {
        for (var m in anthropicModels()) if (m.id == arguments.id) return m;
        return {};
    }

    /** The effort to send: the one asked for if the model takes it, else the nearest level below (or above) it. */
    public string function effortFor(required struct info, required string wanted) {
        var levels = arguments.info.efforts ?: [];
        if (!arrayLen(levels)) return "";
        if (arrayFind(levels, arguments.wanted)) return arguments.wanted;
        var at = listFind(variables.effortLevels, arguments.wanted);
        for (var i = at - 1; i >= 1; i--) if (arrayFind(levels, listGetAt(variables.effortLevels, i))) return listGetAt(variables.effortLevels, i);
        return levels[1];
    }

    private struct function modelEntry(required struct m) {
        var caps = isStruct(arguments.m.capabilities ?: "") ? arguments.m.capabilities : {};
        var efforts = [];
        if (isStruct(caps.effort ?: "") && (caps.effort.supported ?: false) == true) {
            for (var level in listToArray(variables.effortLevels)) if (isStruct(caps.effort[level] ?: "") && (caps.effort[level].supported ?: false) == true) arrayAppend(efforts, level);
        }
        return {
            id: arguments.m.id ?: "", name: arguments.m.display_name ?: (arguments.m.id ?: ""), created: left(arguments.m.created_at ?: "", 10),
            context: val(arguments.m.max_input_tokens ?: 0), output: val(arguments.m.max_tokens ?: 0),
            vision: (caps.image_input.supported ?: false) == true,
            efforts: efforts,
            adaptive: (caps.thinking.types.adaptive.supported ?: false) == true,
            structured: (caps.structured_outputs.supported ?: true) == true
        };
    }

    // ---------------------------------------------------------------- providers

    private struct function call(required string system, required string prompt, struct opts = {}, struct schema = {}) {
        if (!isConfigured()) throw(type = "DotCFPress.AI", message = "No AI is set up: Settings, AI");
        var s = settings();
        var image = "";
        if (structKeyExists(arguments.opts, "image")) image = isBinary(arguments.opts.image) ? toBase64(arguments.opts.image) : arguments.opts.image;
        var mediaType = arguments.opts.mediaType ?: "image/jpeg";
        var maxTokens = val(arguments.opts.maxTokens ?: 16000);
        var effort = arguments.opts.effort ?: (s.effort ?: "medium");
        var result = s.provider == "anthropic"
            ? anthropic(arguments.system, arguments.prompt, image, mediaType, maxTokens, effort, arguments.schema)
            : openAiStyle(s.provider, arguments.system, arguments.prompt, image, mediaType, maxTokens, arguments.schema);
        countUsage(result.inputTokens, result.outputTokens);
        return result;
    }

    private struct function anthropic(string system, string prompt, string image, string mediaType, numeric maxTokens, string effort, struct schema) {
        var s = settings();
        var m = model(len(arguments.image) > 0);
        // The model's own limits, from the Models API list (Settings, AI); unknown models get the request as asked.
        var info = modelInfo(m);
        var known = !structIsEmpty(info);
        if (known && len(arguments.image) && !info.vision)
            throw(type = "DotCFPress.AI", message = "#info.name# doesn't read images: choose a vision model in Settings, AI");
        var maxTokens = known && info.output > 0 ? min(arguments.maxTokens, info.output) : arguments.maxTokens;
        var system = arguments.system;
        var structured = !structIsEmpty(arguments.schema) && (!known || info.structured);
        if (!structIsEmpty(arguments.schema) && !structured)
            system &= chr(10) & chr(10) & "Reply with one JSON object only, no other text, following this JSON Schema:" & chr(10) & serializeJSON(arguments.schema);
        var content = [];
        if (len(arguments.image))
            arrayAppend(content, { "type": "image", "source": { "type": "base64", "media_type": arguments.mediaType, "data": arguments.image } });
        arrayAppend(content, { "type": "text", "text": arguments.prompt });
        var body = {
            "model": m,
            "max_tokens": maxTokens,
            "system": system,
            "messages": [{ "role": "user", "content": content }]
        };
        var outputConfig = {};
        if (known) {
            var effort = listFind(variables.effortLevels, arguments.effort) ? effortFor(info, arguments.effort) : "";
            if (len(effort)) outputConfig["effort"] = effort;
        } else if (listFind(variables.effortLevels, arguments.effort) && reFindNoCase("^claude-(opus|sonnet|fable|haiku)-5", m)) {
            outputConfig["effort"] = arguments.effort;
        }
        if (structured) outputConfig["format"] = { "type": "json_schema", "schema": arguments.schema };
        if (!structIsEmpty(outputConfig)) body["output_config"] = outputConfig;
        var headers = { "x-api-key": trim(s.apiKey), "anthropic-version": variables.anthropicVersion };
        if (listFindNoCase(variables.fallbackModels, m)) {
            body["fallbacks"] = "default";
            headers["anthropic-beta"] = "server-side-fallback-2026-07-01";
        }
        var endpoint = len(trim(s.baseUrl ?: "")) ? reReplace(trim(s.baseUrl), "/+$", "") & "/v1/messages" : "https://api.anthropic.com/v1/messages";
        var reply = post(endpoint, headers, body);
        if ((reply.stop_reason ?: "") == "refusal")
            throw(type = "DotCFPress.AI", message = "The model declined this request" & (isStruct(reply.stop_details ?: "") ? " (" & (reply.stop_details.category ?: "") & ")" : ""));
        var text = "";
        for (var block in reply.content ?: []) if ((block.type ?: "") == "text") text &= block.text;
        if ((reply.stop_reason ?: "") == "max_tokens" && !structIsEmpty(arguments.schema))
            throw(type = "DotCFPress.AI", message = "The reply was cut off before it was complete; try again with less input");
        return { text: text, inputTokens: val(reply.usage.input_tokens ?: 0), outputTokens: val(reply.usage.output_tokens ?: 0) };
    }

    private struct function openAiStyle(string provider, string system, string prompt, string image, string mediaType, numeric maxTokens, struct schema) {
        var s = settings();
        var base = arguments.provider == "openai" && !len(trim(s.baseUrl ?: "")) ? "https://api.openai.com/v1" : reReplace(trim(s.baseUrl), "/+$", "");
        var userContent = arguments.prompt;
        if (len(arguments.image)) {
            userContent = [
                { "type": "text", "text": arguments.prompt },
                { "type": "image_url", "image_url": { "url": "data:" & arguments.mediaType & ";base64," & arguments.image } }
            ];
        }
        var system = arguments.system;
        var body = {
            "model": model(len(arguments.image) > 0),
            "messages": [{ "role": "system", "content": system }, { "role": "user", "content": userContent }]
        };
        if (arguments.provider == "openai") body["max_completion_tokens"] = arguments.maxTokens;
        else body["max_tokens"] = arguments.maxTokens;
        if (!structIsEmpty(arguments.schema)) {
            if (arguments.provider == "openai") {
                body["response_format"] = { "type": "json_schema", "json_schema": { "name": "result", "strict": true, "schema": arguments.schema } };
            } else {
                // Servers differ in what they support: the schema goes in the instructions, and the reply is parsed.
                body.messages[1].content = system & chr(10) & chr(10) & "Reply with one JSON object only, no other text, following this JSON Schema:" & chr(10) & serializeJSON(arguments.schema);
            }
        }
        var headers = {};
        if (len(trim(s.apiKey ?: ""))) headers["Authorization"] = "Bearer " & trim(s.apiKey);
        var reply = post(base & "/chat/completions", headers, body);
        var choice = (reply.choices ?: [{}])[1];
        if (len(choice.message.refusal ?: "")) throw(type = "DotCFPress.AI", message = "The model declined this request: " & choice.message.refusal);
        var text = choice.message.content ?: "";
        if (isArray(text)) {
            var joined = "";
            for (var part in text) joined &= part.text ?: "";
            text = joined;
        }
        return { text: text, inputTokens: val(reply.usage.prompt_tokens ?: 0), outputTokens: val(reply.usage.completion_tokens ?: 0) };
    }

    /** GETs JSON (the Models API). Errors carry the provider's message. */
    private struct function getJson(required string endpoint, required struct headers) {
        var res = {};
        cfhttp(url = arguments.endpoint, method = "GET", timeout = 30, result = "local.res", charset = "utf-8", throwOnError = false) {
            cfhttpparam(type = "header", name = "User-Agent", value = "DotCFPress/#variables.app.version#");
            for (var h in arguments.headers) cfhttpparam(type = "header", name = h, value = arguments.headers[h]);
        }
        var code = val(listFirst(res.statusCode ?: "0", " "));
        var data = variables.app.util.fromJson(res.fileContent ?: "", {});
        if (code >= 200 && code < 300 && isStruct(data)) return data;
        var message = isStruct(data) && isStruct(data.error ?: "") ? (data.error.message ?: "") : "";
        throw(type = "DotCFPress.AI", message = "The AI provider answered #code == 0 ? 'nothing (no connection)' : code#" & (len(message) ? ": " & message : ""));
    }

    /** POSTs JSON; retries once on 429, 5xx and 529 (overloaded). Errors carry the provider's message. */
    private struct function post(required string endpoint, required struct headers, required struct body) {
        var timeout = max(30, val(settings().timeoutSeconds ?: 180));
        var payload = serializeJSON(arguments.body);
        for (var attempt = 1; attempt <= 2; attempt++) {
            var res = {};
            cfhttp(url = arguments.endpoint, method = "POST", timeout = timeout, result = "local.res", charset = "utf-8", throwOnError = false) {
                cfhttpparam(type = "header", name = "Content-Type", value = "application/json");
                cfhttpparam(type = "header", name = "User-Agent", value = "DotCFPress/#variables.app.version#");
                for (var h in arguments.headers) cfhttpparam(type = "header", name = h, value = arguments.headers[h]);
                cfhttpparam(type = "body", value = payload);
            }
            var code = val(listFirst(res.statusCode ?: "0", " "));
            var data = variables.app.util.fromJson(res.fileContent ?: "", {});
            if (code >= 200 && code < 300 && isStruct(data)) return data;
            if (attempt == 1 && (code == 429 || code >= 500 || code == 0)) {
                sleep(2000);
                continue;
            }
            var message = "";
            if (isStruct(data) && isStruct(data.error ?: "")) message = data.error.message ?: "";
            throw(type = "DotCFPress.AI", message = "The AI provider answered #code == 0 ? 'nothing (no connection)' : code#" & (len(message) ? ": " & message : ""),
                detail = len(message) ? "" : left(res.fileContent ?: (res.errorDetail ?: ""), 300));
        }
        return {};
    }

    /** The first JSON object in a reply (some servers wrap it in a code block or a sentence). */
    public any function parseJson(required string text) {
        var t = trim(arguments.text);
        if (isJSON(t)) return deserializeJSON(t);
        t = reReplace(t, "^```(?:json)?\s*|\s*```$", "", "all");
        if (isJSON(t)) return deserializeJSON(t);
        var start = find("{", t);
        var stop = len(t) - find("}", reverse(t)) + 1;
        if (start > 0 && stop > start && isJSON(mid(t, start, stop - start + 1))) return deserializeJSON(mid(t, start, stop - start + 1));
        return "";
    }

    private void function countUsage(numeric inputTokens = 0, numeric outputTokens = 0) {
        try {
            var u = duplicate(variables.app.options.get("ai.usage", {}));
            u.requests = val(u.requests ?: 0) + 1;
            u.inputTokens = val(u.inputTokens ?: 0) + arguments.inputTokens;
            u.outputTokens = val(u.outputTokens ?: 0) + arguments.outputTokens;
            variables.app.options.set("ai.usage", u);
        } catch (any ignored) {}
    }

}
