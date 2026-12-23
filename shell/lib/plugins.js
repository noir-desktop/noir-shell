.pragma library

var BUILTIN_IDS = ["weather", "updates"];
var LOCAL_PREFIX = "local.";
var SLUG_PATTERN = /^[a-z][a-z0-9-]{0,47}(?![\s\S])/;
var MAX_NAME_LENGTH = 80;
var MAX_VERSION_LENGTH = 32;
var MAX_ICON_LENGTH = 64;
var ICON_PATTERN = /^[a-z0-9-]+$/;
var MAX_MANIFEST_BYTES = 8192;
var MAX_STDOUT_BYTES = 32768;
var MAX_DETAIL_LENGTH = 500;
var MAX_TITLE_LENGTH = 80;
var ACTION_ID_PATTERN = /^[a-z][a-z0-9-]{0,47}(?![\s\S])/;
var MAX_ACTIONS = 4;
var PLUGIN_ITEM_ID = "plugins";

function isSlug(value) {
    return typeof value === "string" && SLUG_PATTERN.test(value);
}

function isLocalId(value) {
    if (typeof value !== "string") {
        return false;
    }
    if (value.indexOf(LOCAL_PREFIX) !== 0) {
        return false;
    }
    return isSlug(value.slice(LOCAL_PREFIX.length));
}

function isBuiltinId(value) {
    return value === "weather" || value === "updates";
}

function isPluginId(value) {
    return isBuiltinId(value) || isLocalId(value);
}

function idFromSlug(slug) {
    if (!isSlug(slug)) {
        return null;
    }
    return LOCAL_PREFIX + slug;
}

function slugFromId(id) {
    if (!isLocalId(id)) {
        return null;
    }
    return id.slice(LOCAL_PREFIX.length);
}

function defaultEnabled(id) {
    if (id === "weather" || id === "updates") {
        return true;
    }
    return false;
}

function parsePluginsEnabled(raw) {
    if (raw === undefined) {
        return { value: {}, valid: true };
    }
    if (raw === null || typeof raw !== "object" || Array.isArray(raw)) {
        return { value: {}, valid: false };
    }
    var out = {};
    var valid = true;
    var keys = Object.keys(raw);
    for (var i = 0; i < keys.length; i++) {
        var key = keys[i];
        var val = raw[key];
        if (!isPluginId(key)) {
            valid = false;
            continue;
        }
        if (typeof val !== "boolean") {
            valid = false;
            continue;
        }
        out[key] = val;
    }
    return { value: out, valid: valid };
}

function effectiveEnabled(id, pluginsEnabled, fallback) {
    var map = pluginsEnabled && typeof pluginsEnabled === "object" ? pluginsEnabled : {};
    if (Object.prototype.hasOwnProperty.call(map, id) && typeof map[id] === "boolean") {
        return map[id];
    }
    if (typeof fallback === "boolean") {
        return fallback;
    }
    return defaultEnabled(id);
}

function updatesEffective(pluginsEnabled, legacyEnabled) {
    var map = pluginsEnabled && typeof pluginsEnabled === "object" ? pluginsEnabled : {};
    if (Object.prototype.hasOwnProperty.call(map, "updates") && typeof map["updates"] === "boolean") {
        return map["updates"];
    }
    if (typeof legacyEnabled === "boolean") {
        return legacyEnabled;
    }
    return true;
}

function normalizeEntries(entries) {
    var out = [];
    var seen = {};
    var list = Array.isArray(entries) ? entries : [];
    for (var i = 0; i < list.length; i++) {
        var e = list[i] || {};
        if (!isPluginId(e.id)) {
            continue;
        }
        if (seen[e.id]) {
            continue;
        }
        seen[e.id] = true;
        out.push({
            id: e.id,
            name: typeof e.name === "string" && e.name !== "" ? e.name : e.id,
            version: typeof e.version === "string" ? e.version : "",
            icon: typeof e.icon === "string" ? e.icon : "",
            surfaces: manifestSurfaces(e),
            source: e.source === "local" ? "local" : "builtin",
            enabled: typeof e.enabled === "boolean" ? e.enabled : defaultEnabled(e.id),
            available: e.available === false ? false : true,
            error: typeof e.error === "string" ? e.error : "",
            settings: e.settingsFields !== undefined ? e.settingsFields : (Array.isArray(e.settings) ? e.settings : null),
            settingsError: e.settingsError === true
        });
    }
    var hasWeather = seen["weather"] === true;
    var hasUpdates = seen["updates"] === true;
    if (!hasWeather) {
        out.unshift({ id: "weather", name: "Weather", version: "", source: "builtin", surfaces: ["bar"], enabled: true, available: true, error: "" });
    }
    if (!hasUpdates) {
        var idx = 1;
        if (out.length === 0) {
            idx = 0;
        } else if (out.length === 1 && out[0].id === "weather") {
            idx = 1;
        }
        out.splice(idx, 0, { id: "updates", name: "Updates", version: "", source: "builtin", surfaces: ["bar"], enabled: true, available: true, error: "" });
    }
    return out;
}

function surfacePluginIds(entries, surface) {
    return entries.filter(function(entry) {
        return entry.source === "local" && entry.enabled && entry.available
            && entry.surfaces.indexOf(surface) !== -1;
    }).map(function(entry) { return entry.id; });
}

function barPluginIds(entries) {
    return surfacePluginIds(entries, "bar");
}

function launcherPluginIds(entries) {
    return surfacePluginIds(entries, "launcher");
}

function widgetPluginIds(entries) {
    return surfacePluginIds(entries, "widgets");
}

function manifestSurfaces(raw) {
    return raw.surfaces === undefined ? ["bar"] : raw.surfaces;
}

// A plugin is configurable when it declares settings fields or a widget
// card: the config window mixes both. Enabled state dims the gear instead.
function isConfigurable(item) {
    if (!item || typeof item !== "object") {
        return false;
    }
    if (Array.isArray(item.settingsFields) && item.settingsFields.length > 0) {
        return true;
    }
    if (Array.isArray(item.settings) && item.settings.length > 0) {
        return true;
    }
    const surfaces = manifestSurfaces(item);
    return Array.isArray(surfaces) && surfaces.indexOf("widgets") !== -1;
}

function validateManifest(raw, dirName) {
    if (raw === null || typeof raw !== "object" || Array.isArray(raw)) {
        return { ok: false, error: "invalid manifest" };
    }
    if (raw.apiVersion !== 1) {
        return { ok: false, error: "unsupported version" };
    }
    if (typeof raw.id !== "string" || typeof raw.name !== "string" || typeof raw.version !== "string") {
        return { ok: false, error: "invalid manifest" };
    }
    if (!isSlug(raw.id) || raw.id !== dirName) {
        return { ok: false, error: "invalid id" };
    }
    if (raw.id === "config" || raw.id === "plugins" || raw.id === "themes") {
        return { ok: false, error: "reserved settings id" };
    }
    if (raw.name.length < 1 || raw.name.length > MAX_NAME_LENGTH) {
        return { ok: false, error: "invalid name" };
    }
    if (raw.version.length < 1 || raw.version.length > MAX_VERSION_LENGTH) {
        return { ok: false, error: "invalid version" };
    }
    var surfaces = manifestSurfaces(raw);
    if (!Array.isArray(surfaces) || surfaces.length < 1 || surfaces.length > 3
        || surfaces.some(function(surface, index) {
            return (surface !== "bar" && surface !== "launcher" && surface !== "widgets")
                || surfaces.indexOf(surface) !== index;
        })) {
        return { ok: false, error: "invalid surfaces" };
    }
    if (raw.kind !== undefined && raw.kind !== "adapter" && raw.kind !== "qml") {
        return { ok: false, error: "invalid kind" };
    }
    // Widget cards render QML components, launcher rows query adapters:
    // adapters never declare widgets. A native plugin may declare
    // launcher only when it also ships an executable run (checked at
    // discovery: the error is "not executable" for a missing run).
    if (raw.kind !== "qml" && surfaces.indexOf("widgets") !== -1) {
        return { ok: false, error: "invalid surfaces" };
    }
    // Shape only: the runner checks the icon against the shipped set.
    if (typeof raw.icon !== "string" || raw.icon.length < 1
        || raw.icon.length > MAX_ICON_LENGTH || !ICON_PATTERN.test(raw.icon)) {
        return { ok: false, error: "invalid icon" };
    }
    if (raw.refreshSeconds !== undefined) {
        if (surfaces.indexOf("bar") === -1 || typeof raw.refreshSeconds !== "number" || !isFinite(raw.refreshSeconds)
            || Math.floor(raw.refreshSeconds) !== raw.refreshSeconds
            || raw.refreshSeconds < 30 || raw.refreshSeconds > 3600) {
            return { ok: false, error: "invalid refresh" };
        }
    }
    if (raw.background !== undefined && (surfaces.indexOf("bar") === -1 || typeof raw.background !== "boolean")) {
        return { ok: false, error: "invalid background" };
    }
    if (raw.background === true && raw.refreshSeconds === undefined) {
        return { ok: false, error: "background requires refresh" };
    }
    return { ok: true, error: "" };
}

function hasControlChars(text) {
    for (var i = 0; i < text.length; i++) {
        var code = text.charCodeAt(i);
        if (code < 32 || code === 127) {
            return true;
        }
    }
    return false;
}

function validateAction(action, seen) {
    if (action === null || typeof action !== "object" || Array.isArray(action)) {
        return "invalid action";
    }
    if (typeof action.id !== "string" || typeof action.label !== "string") {
        return "invalid action";
    }
    if (action.id === "refresh") {
        return "reserved action";
    }
    if (!ACTION_ID_PATTERN.test(action.id)) {
        return "invalid action";
    }
    if (seen[action.id]) {
        return "duplicate action";
    }
    if (action.label.length < 1 || action.label.length > MAX_TITLE_LENGTH || hasControlChars(action.label)) {
        return "invalid action";
    }
    return "";
}

function validateAdapterResponse(raw) {
    var data = raw;
    if (typeof raw === "string") {
        try {
            data = JSON.parse(raw);
        } catch (e) {
            return { ok: false, error: "invalid data", title: "", detail: "", actions: [] };
        }
    }
    if (data === null || typeof data !== "object" || Array.isArray(data)) {
        return { ok: false, error: "invalid data", title: "", detail: "", actions: [] };
    }
    if (typeof data.title !== "string" || data.title.length < 1
        || data.title.length > MAX_TITLE_LENGTH || hasControlChars(data.title)) {
        return { ok: false, error: "invalid data", title: "", detail: "", actions: [] };
    }
    var detail = "";
    if (data.detail !== undefined) {
        if (typeof data.detail !== "string" || data.detail.length > MAX_DETAIL_LENGTH || hasControlChars(data.detail)) {
            return { ok: false, error: "invalid data", title: "", detail: "", actions: [] };
        }
        detail = data.detail;
    }
    var actions = [];
    if (data.actions !== undefined) {
        if (!Array.isArray(data.actions) || data.actions.length > MAX_ACTIONS) {
            return { ok: false, error: "invalid data", title: "", detail: "", actions: [] };
        }
        var seen = {};
        for (var i = 0; i < data.actions.length; i++) {
            var err = validateAction(data.actions[i], seen);
            if (err !== "") {
                return { ok: false, error: "invalid data", title: "", detail: "", actions: [] };
            }
            seen[data.actions[i].id] = true;
            actions.push({ id: data.actions[i].id, label: data.actions[i].label });
        }
    }
    var deadline = data.deadlineMs;
    if (deadline !== undefined && (typeof deadline !== "number" || !Number.isSafeInteger(deadline) || deadline <= 0)) {
        return { ok: false, error: "invalid data", title: "", detail: "", actions: [] };
    }
    var duration = data.durationMs;
    var remaining = data.remainingMs;
    if (duration !== undefined || remaining !== undefined) {
        if (!Number.isSafeInteger(duration) || duration <= 0
            || !Number.isSafeInteger(remaining) || remaining < 0 || remaining > duration) {
            return { ok: false, error: "invalid data", title: "", detail: "", actions: [] };
        }
    }
    return { ok: true, error: "", title: data.title, detail: detail, actions: actions,
        deadlineMs: deadline || 0, durationMs: duration || 0, remainingMs: remaining || 0 };
}

function countdownRemaining(data, nowMs) {
    var remaining = data.deadlineMs > 0 ? data.deadlineMs - nowMs : data.remainingMs;
    return Math.max(0, Math.min(data.durationMs, remaining));
}

function countdownProgress(data, nowMs) {
    return data.durationMs > 0 ? countdownRemaining(data, nowMs) / data.durationMs : 0;
}

function countdownText(deadlineMs, nowMs) {
    var seconds = Math.max(0, Math.ceil((deadlineMs - nowMs) / 1000));
    var minutes = Math.floor(seconds / 60);
    return String(minutes).padStart(2, "0") + ":" + String(seconds % 60).padStart(2, "0");
}

function pluginsBarPlacement(singleLayout, fourLayout, layoutMode) {
    var item = PLUGIN_ITEM_ID;
    if (layoutMode === "four") {
        var four = fourLayout || {};
        var bottom = four.bottom || { leading: [], center: [], trailing: [] };
        var all = (bottom.leading || []).concat(bottom.center || [], bottom.trailing || []);
        if (all.indexOf(item) !== -1) {
            return { edge: "bottom", group: "trailing", index: (bottom.trailing || []).indexOf(item) };
        }
        var settingsIdx = -1;
        var settingsGroup = "";
        var groups = ["leading", "center", "trailing"];
        for (var g = 0; g < groups.length; g++) {
            var list = bottom[groups[g]] || [];
            var at = list.indexOf("settings");
            if (at !== -1) {
                settingsGroup = groups[g];
                settingsIdx = at;
                break;
            }
        }
        if (settingsIdx !== -1) {
            return { edge: "bottom", group: settingsGroup, index: settingsIdx };
        }
        return { edge: "bottom", group: "trailing", index: (bottom.trailing || []).length };
    }
    var single = singleLayout || { leading: [], center: [], trailing: [] };
    var flat = (single.leading || []).concat(single.center || [], single.trailing || []);
    if (flat.indexOf(item) !== -1) {
        return { edge: "single", group: "trailing", index: (single.trailing || []).indexOf(item) };
    }
    var sIdx = (single.trailing || []).indexOf("settings");
    if (sIdx !== -1) {
        return { edge: "single", group: "trailing", index: sIdx };
    }
    return { edge: "single", group: "trailing", index: (single.trailing || []).length };
}

function validText(value, minimum, maximum) {
    return typeof value === "string" && Array.from(value).length >= minimum
        && Array.from(value).length <= maximum && !hasControlChars(value);
}

function launcherError(error) {
    return { ok: false, error: error, value: {} };
}

function launcherObject(raw) {
    if (typeof raw === "string") {
        try { raw = JSON.parse(raw); } catch (error) { return null; }
    }
    return raw && typeof raw === "object" && !Array.isArray(raw) ? raw : null;
}

function validateLauncherResponse(raw) {
    var data = launcherObject(raw);
    if (!data || !Array.isArray(data.items)) return launcherError("invalid response");
    if (data.items.length > 50) return launcherError("too many items");
    var items = [];
    var seen = new Set();
    for (var item of data.items) {
        if (!launcherObject(item) || !validText(item.id, 1, 128) || !validText(item.title, 1, 120)
            || (item.subtitle !== undefined && !validText(item.subtitle, 0, 160))
            || (item.icon !== undefined && (!validText(item.icon, 1, MAX_ICON_LENGTH) || !ICON_PATTERN.test(item.icon)))) {
            return launcherError("invalid item");
        }
        if (seen.has(item.id)) return launcherError("duplicate item id");
        seen.add(item.id);
        if (!Array.isArray(item.actions)) return launcherError("invalid action");
        if (item.actions.length > MAX_ACTIONS) return launcherError("too many actions");
        var actions = [];
        var actionIds = new Set();
        for (var action of item.actions) {
            if (!launcherObject(action) || !isSlug(action.id) || !validText(action.label, 1, 40)
                || actionIds.has(action.id)) return launcherError("invalid action");
            var cleanedAction = { id: action.id, label: action.label };
            for (var flag of ["primary", "destructive"]) {
                if (action[flag] !== undefined) {
                    if (typeof action[flag] !== "boolean") return launcherError("invalid action");
                    cleanedAction[flag] = action[flag];
                }
            }
            actionIds.add(action.id);
            actions.push(cleanedAction);
        }
        for (var flag of ["primary", "destructive"]) {
            if (actions.filter(function(action) { return action[flag] === true; }).length > 1)
                return launcherError("multiple " + flag + " actions");
        }
        var cleaned = { id: item.id, title: item.title, actions: actions };
        if (item.subtitle) cleaned.subtitle = item.subtitle;
        if (item.icon) cleaned.icon = item.icon;
        items.push(cleaned);
    }
    return { ok: true, error: "", value: { items: items } };
}

function validateActivateResponse(raw) {
    var data = launcherObject(raw);
    if (!data || typeof data.ok !== "boolean"
        || (data.close !== undefined && typeof data.close !== "boolean")
        || (data.message !== undefined && !validText(data.message, 0, 120)))
        return launcherError("invalid response");
    var value = { ok: data.ok, close: data.close === undefined ? true : data.close };
    if (data.message !== undefined) value.message = data.message;
    return { ok: true, error: "", value: value };
}

function launcherCommand(kind, hostPath, pluginDir, args) {
    if (!args || typeof args.query !== "string" || Array.from(args.query).length > 200) return null;
    if (kind !== "query" && kind !== "activate") return null;
    var command = ["python3", hostPath, "launcher-" + kind, "--dir", pluginDir, "--query", args.query];
    if (kind === "query") {
        if (!Number.isInteger(args.limit) || args.limit < 1 || args.limit > 50) return null;
        command.push("--limit", String(args.limit));
    } else {
        if (!validText(args.itemId, 1, 128) || !isSlug(args.actionId)) return null;
        command.push("--item-id", args.itemId, "--action-id", args.actionId);
    }
    if (args.settings !== undefined) command.push("--settings", JSON.stringify(args.settings));
    return command;
}
