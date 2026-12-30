import QtQuick
import qs.sdk

PluginMain {
    id: root

    readonly property bool allowedNetwork: plugin !== null && plugin.permissions.has("network")
    readonly property bool allowedExec: plugin !== null && plugin.permissions.has("exec")
    readonly property bool watched: faces > 0 || popupShown

    property int faces: 0
    property bool popupShown: false
    property bool discovering: false
    property string expandedIp: ""
    property string lastError: ""
    property int sleepRemainingSec: 0
    property bool sleepPaused: false
    property int masterBri: 100
    property bool _masterBriTouched: false

    // Merged state map keyed by normalized host/ip
    // Each entry: { ip, name, customName, source: "manual"|"mdns", online, on, bri, lastBri, failCount, rgb: [r,g,b], hue, presetId, presets: [{id, name}], presetsLoaded }
    property var lampMap: ({})
    property var manualOrder: []
    property var discoveredIps: []
    property var hiddenIps: []
    property var lampIps: []
    property string _lastManualRaw: ""
    property var _pendingTimers: ({})
    property var _pendingPayloads: ({})
    property var _lastCommandAt: ({})

    function tr(key, fallback) {
        return plugin ? plugin.t(key, fallback) : fallback;
    }

    function _loadHiddenIps() {
        if (!plugin) return [];
        try {
            const raw = String(plugin.setting("hiddenIps", "") || "");
            if (raw === "") return [];
            const arr = JSON.parse(raw);
            return Array.isArray(arr) ? arr.map(x => String(x)) : [];
        } catch (e) {
            return [];
        }
    }

    function _saveHiddenIps(list) {
        hiddenIps = list;
        if (plugin) plugin.setSetting("hiddenIps", JSON.stringify(list));
    }

    function _rebuildLampIps() {
        const result = [];
        const seen = {};
        for (const ip of manualOrder) {
            if (!seen[ip] && hiddenIps.indexOf(ip) === -1) {
                seen[ip] = true;
                result.push(ip);
            }
        }
        for (const ip of discoveredIps) {
            if (!seen[ip] && hiddenIps.indexOf(ip) === -1) {
                seen[ip] = true;
                result.push(ip);
            }
        }
        // Only reassign when the IP list actually changes so Repeater never destroys active delegates during drag
        if (result.length !== lampIps.length || result.some((ip, i) => ip !== lampIps[i])) {
            lampIps = result;
        }
    }

    readonly property var lamps: {
        const result = [];
        for (const ip of lampIps) {
            if (lampMap[ip]) result.push(lampMap[ip]);
        }
        return result;
    }

    readonly property bool anyOn: lamps.some(l => l.online && l.on)
    readonly property int onlineCount: lamps.filter(l => l.online).length
    readonly property int avgBrightness: {
        const active = lamps.filter(l => l.online && l.on);
        if (active.length === 0) return 0;
        const sum = active.reduce((acc, l) => acc + l.bri, 0);
        return Math.round(sum / active.length);
    }

    readonly property int timeoutMs: {
        const val = plugin ? Number(plugin.setting("timeoutMs", "1500")) : 1500;
        return val > 0 ? val : 1500;
    }
    readonly property int scrollStep: {
        const val = plugin ? Number(plugin.setting("scrollStep", "5")) : 5;
        return val > 0 ? val : 5;
    }
    readonly property int pollIntervalMs: {
        const base = plugin ? Number(plugin.setting("pollIntervalSec", "15")) : 15;
        const sec = popupShown ? Math.min(5, base > 0 ? base : 15) : (base > 0 ? base : 15);
        return Math.max(3000, sec * 1000);
    }

    function normalizeHost(raw) {
        let s = String(raw || "").trim();
        s = s.replace(/^https?:\/\//i, "").replace(/\/.*$/, "").trim();
        return s;
    }

    function parseEntry(rawEntry) {
        const trimmed = String(rawEntry || "").trim();
        if (trimmed === "") return null;
        // Support "192.168.1.50:Strip", "192.168.1.50:8080:Strip", or "http://192.168.1.50:8080"
        const cleaned = trimmed.replace(/^https?:\/\//i, "").replace(/\/.*$/, "");
        let host = cleaned;
        let label = "";
        const firstColon = cleaned.indexOf(":");
        if (firstColon > 0) {
            const afterFirst = cleaned.slice(firstColon + 1);
            if (/^\d+$/.test(afterFirst)) {
                host = cleaned;
            } else {
                const portMatch = afterFirst.match(/^(\d+):(.*)$/);
                if (portMatch) {
                    host = cleaned.slice(0, firstColon) + ":" + portMatch[1];
                    label = portMatch[2].trim();
                } else {
                    host = cleaned.slice(0, firstColon).trim();
                    label = afterFirst.trim();
                }
            }
        }
        host = normalizeHost(host);
        if (host === "") return null;
        return { host: host, label: label };
    }

    function parseManualSetting() {
        const raw = plugin ? String(plugin.setting("lamps", "") || "") : "";
        const parts = raw.split(/[,;\n]+/);
        const order = [];
        const customNames = {};
        for (const part of parts) {
            const entry = parseEntry(part);
            if (!entry) continue;
            if (order.indexOf(entry.host) === -1) order.push(entry.host);
            if (entry.label !== "") customNames[entry.host] = entry.label;
        }
        return { order: order, customNames: customNames, raw: raw };
    }

    function syncManualLamps() {
        const parsed = parseManualSetting();
        _lastManualRaw = parsed.raw;
        manualOrder = parsed.order;
        const next = Object.assign({}, lampMap);
        for (const ip of parsed.order) {
            const existing = next[ip];
            if (existing) {
                const updated = Object.assign({}, existing, {
                    source: "manual",
                    customName: parsed.customNames[ip] || ""
                });
                if (updated.customName !== "") updated.name = updated.customName;
                next[ip] = updated;
            } else {
                next[ip] = makeLamp(ip, parsed.customNames[ip] || ip, parsed.customNames[ip] || "", "manual");
            }
        }
        lampMap = next;
        _rebuildLampIps();
        return parsed.order;
    }

    function makeLamp(ip, name, customName, source) {
        return {
            ip: ip,
            name: name || ip,
            customName: customName || "",
            source: source || "manual",
            online: false,
            on: false,
            bri: 0,
            lastBri: 100,
            failCount: 0,
            rgb: [199, 217, 126],
            hue: 72,
            presetId: -1,
            presets: [],
            presetsLoaded: false
        };
    }

    function rgbToHue(r, g, b, fallbackHue) {
        r /= 255; g /= 255; b /= 255;
        const max = Math.max(r, g, b), min = Math.min(r, g, b);
        const d = max - min;
        // Keep previous hue for white/near-neutral colors instead of snapping to red (0)
        if (d < 0.05) return fallbackHue !== undefined ? fallbackHue : 72;
        let h = 0;
        if (max === r) h = ((g - b) / d) % 6;
        else if (max === g) h = (b - r) / d + 2;
        else h = (r - g) / d + 4;
        h = Math.round(h * 60);
        return h < 0 ? h + 360 : h;
    }

    function hueToRgb(h) {
        const s = 0.85, l = 0.55;
        const c = (1 - Math.abs(2 * l - 1)) * s;
        const x = c * (1 - Math.abs(((h / 60) % 2) - 1));
        const m = l - c / 2;
        let r = 0, g = 0, b = 0;
        if (h < 60) { r = c; g = x; }
        else if (h < 120) { r = x; g = c; }
        else if (h < 180) { g = c; b = x; }
        else if (h < 240) { g = x; b = c; }
        else if (h < 300) { r = x; b = c; }
        else { r = c; b = x; }
        return [
            Math.round((r + m) * 255),
            Math.round((g + m) * 255),
            Math.round((b + m) * 255)
        ];
    }

    function rgbHex(rgb) {
        if (!rgb || rgb.length < 3) return "#c7d97e";
        const hex = n => Math.max(0, Math.min(255, Math.round(n))).toString(16).padStart(2, "0");
        return "#" + hex(rgb[0]) + hex(rgb[1]) + hex(rgb[2]);
    }

    function updateLamp(ip, patch) {
        const current = lampMap[ip];
        if (!current) return;
        const next = Object.assign({}, lampMap);
        next[ip] = Object.assign({}, current, patch);
        lampMap = next;
    }

    function _markFailure(ip) {
        const current = lampMap[ip];
        if (!current) return;
        const fails = (current.failCount || 0) + 1;
        // Require 2 consecutive failures before marking offline to avoid flicker on brief Wi-Fi drops
        updateLamp(ip, { failCount: fails, online: fails >= 2 ? false : current.online });
    }

    function applyStateJson(ip, json) {
        if (!json || typeof json !== "object") return;
        // WLED returns {"success": true} on POST without v:true — ignore non-state payloads
        if (json.on === undefined && json.bri === undefined) return;
        const current = lampMap[ip];
        if (!current) return;
        const on = json.on !== undefined ? json.on === true : current.on;
        const briPct = json.bri !== undefined
            ? Math.max(0, Math.min(100, Math.round((Number(json.bri) / 255) * 100)))
            : current.bri;
        const lastBri = briPct > 0 ? briPct : (current.lastBri > 0 ? current.lastBri : 100);
        let rgb = current.rgb;
        if (Array.isArray(json.seg) && json.seg.length > 0 && Array.isArray(json.seg[0].col) && Array.isArray(json.seg[0].col[0])) {
            const c = json.seg[0].col[0];
            rgb = [Number(c[0]) || 0, Number(c[1]) || 0, Number(c[2]) || 0];
        }
        const presetId = json.ps !== undefined ? Number(json.ps) : current.presetId;
        updateLamp(ip, {
            online: true,
            failCount: 0,
            on: on,
            bri: briPct,
            lastBri: lastBri,
            rgb: rgb,
            hue: rgbToHue(rgb[0], rgb[1], rgb[2], current.hue),
            presetId: presetId
        });
        if (!_masterBriTouched && on && briPct > 0) {
            masterBri = briPct;
        }
    }

    function fetchState(ip) {
        if (!allowedNetwork || !plugin || !lampMap[ip]) return;
        if (_pendingTimers[ip] && _pendingTimers[ip].running) return;
        const reqStartedAt = Date.now();
        plugin.fetch("http://" + ip + "/json/state", { timeout: timeoutMs }, (status, text, json) => {
            if (!lampMap[ip]) return;
            if (status >= 200 && status < 300 && json) {
                // Skip stale poll responses that started before the user's latest command
                if ((_lastCommandAt[ip] || 0) > reqStartedAt) return;
                applyStateJson(ip, json);
                const lamp = lampMap[ip];
                if (lamp && lamp.customName === "" && lamp.name === ip) {
                    fetchInfo(ip);
                }
                if (lamp && !lamp.presetsLoaded && (popupShown || expandedIp === ip)) {
                    fetchPresets(ip);
                }
            } else {
                _markFailure(ip);
            }
        });
    }

    function fetchInfo(ip) {
        if (!allowedNetwork || !plugin || !lampMap[ip]) return;
        plugin.fetch("http://" + ip + "/json/info", { timeout: timeoutMs }, (status, text, json) => {
            if (status >= 200 && status < 300 && json && json.name) {
                const lamp = lampMap[ip];
                if (lamp && lamp.customName === "") {
                    updateLamp(ip, { name: String(json.name).trim() || ip });
                }
            }
        });
    }

    function fetchPresets(ip) {
        if (!allowedNetwork || !plugin || !lampMap[ip]) return;
        plugin.fetch("http://" + ip + "/presets.json", { timeout: timeoutMs + 1000 }, (status, text, json) => {
            if (!lampMap[ip]) return;
            if (status >= 200 && status < 300 && json && typeof json === "object") {
                const list = [];
                for (const key in json) {
                    const id = Number(key);
                    if (!Number.isFinite(id) || id <= 0) continue;
                    const item = json[key];
                    if (item && typeof item === "object" && item.n) {
                        list.push({ id: id, name: String(item.n) });
                    }
                }
                list.sort((a, b) => a.id - b.id);
                updateLamp(ip, { presets: list, presetsLoaded: true });
            } else {
                updateLamp(ip, { presetsLoaded: true });
            }
        });
    }

    function sendState(ip, payload, throttle) {
        if (!allowedNetwork || !plugin) return;
        if (!throttle) {
            delete _pendingPayloads[ip];
            if (_pendingTimers[ip]) _pendingTimers[ip].stop();
            _postState(ip, payload);
            return;
        }
        const merged = Object.assign({}, _pendingPayloads[ip] || {}, payload);
        _pendingPayloads[ip] = merged;
        if (!_pendingTimers[ip]) {
            _pendingTimers[ip] = debounceTimerComp.createObject(root, { targetIp: ip });
        }
        // Throttle instead of restarting so lamps update smoothly while dragging continuously
        if (!_pendingTimers[ip].running) _pendingTimers[ip].start();
    }

    function _postState(ip, payload) {
        _lastCommandAt[ip] = Date.now();
        const body = Object.assign({}, payload, { v: true });
        plugin.fetch("http://" + ip + "/json/state", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify(body),
            timeout: timeoutMs + 500
        }, (status, text, json) => {
            if (!lampMap[ip]) return;
            if (status >= 200 && status < 300) {
                if (json && json.state) applyStateJson(ip, json.state);
                else if (json && (json.on !== undefined || json.bri !== undefined)) applyStateJson(ip, json);
                else updateLamp(ip, { online: true, failCount: 0 });
            } else {
                _markFailure(ip);
            }
        });
    }

    function toggleLamp(ip) {
        const lamp = lampMap[ip];
        if (!lamp) return;
        const nextOn = !lamp.on;
        const restoredBri = lamp.bri > 0 ? lamp.bri : (lamp.lastBri > 0 ? lamp.lastBri : 100);
        updateLamp(ip, { on: nextOn, bri: nextOn ? restoredBri : lamp.bri, lastBri: restoredBri });
        // Send only "on" so WLED natively restores its own previous brightness
        sendState(ip, { on: nextOn }, false);
    }

    function setBrightness(ip, pct) {
        // Keep slider within 1..100 so dragging brightness never accidentally powers off the lamp
        const clamped = Math.max(1, Math.min(100, Math.round(pct)));
        updateLamp(ip, { bri: clamped, lastBri: clamped, on: true });
        sendState(ip, { on: true, bri: Math.max(1, Math.round((clamped / 100) * 255)) }, true);
    }

    function setHue(ip, hue) {
        const h = ((Math.round(hue) % 360) + 360) % 360;
        const rgb = hueToRgb(h);
        const lamp = lampMap[ip];
        const bri = lamp && lamp.bri > 0 ? lamp.bri : (lamp && lamp.lastBri > 0 ? lamp.lastBri : 100);
        updateLamp(ip, { hue: h, rgb: rgb, on: true, bri: bri, lastBri: bri, presetId: -1 });
        sendState(ip, {
            on: true,
            seg: [{ id: 0, pal: 2, col: [rgb] }]
        }, true);
    }

    function setSwatchRgb(ip, rgb) {
        const lamp = lampMap[ip];
        const bri = lamp && lamp.bri > 0 ? lamp.bri : (lamp && lamp.lastBri > 0 ? lamp.lastBri : 100);
        updateLamp(ip, { rgb: rgb, hue: rgbToHue(rgb[0], rgb[1], rgb[2], lamp ? lamp.hue : 72), on: true, bri: bri, lastBri: bri, presetId: -1 });
        sendState(ip, {
            on: true,
            seg: [{ id: 0, pal: 2, col: [rgb] }]
        }, false);
    }

    function applyPreset(ip, presetId) {
        updateLamp(ip, { on: true, presetId: presetId });
        sendState(ip, { on: true, ps: presetId }, false);
    }

    function setAllColor(rgb, throttle) {
        if (!rgb || rgb.length < 3) return;
        const cleanRgb = [
            Math.max(0, Math.min(255, Math.round(rgb[0]))),
            Math.max(0, Math.min(255, Math.round(rgb[1]))),
            Math.max(0, Math.min(255, Math.round(rgb[2])))
        ];
        const h = rgbToHue(cleanRgb[0], cleanRgb[1], cleanRgb[2]);
        for (const lamp of lamps) {
            const bri = lamp.bri > 0 ? lamp.bri : (lamp.lastBri > 0 ? lamp.lastBri : 100);
            updateLamp(lamp.ip, {
                on: true,
                bri: bri,
                lastBri: bri,
                hue: h,
                rgb: cleanRgb,
                presetId: -1
            });
            // pal: 2 is WLED's built-in "* Color 1" palette so every lamp displays the chosen color
            sendState(lamp.ip, {
                on: true,
                seg: [{ id: 0, pal: 2, col: [cleanRgb] }]
            }, throttle === true);
        }
    }

    function setAllHue(hue) {
        const h = ((Math.round(hue) % 360) + 360) % 360;
        setAllColor(hueToRgb(h), true);
    }

    function setAllBrightness(pct) {
        const clamped = Math.max(1, Math.min(100, Math.round(pct)));
        _masterBriTouched = true;
        masterBri = clamped;
        const wledBri = Math.max(1, Math.round((clamped / 100) * 255));
        for (const lamp of lamps) {
            updateLamp(lamp.ip, { on: true, bri: clamped, lastBri: clamped });
            sendState(lamp.ip, { on: true, bri: wledBri }, true);
        }
    }

    function syncFromLamp(sourceIp) {
        const src = lampMap[sourceIp];
        if (!src) return;
        const bri = src.bri > 0 ? src.bri : (src.lastBri > 0 ? src.lastBri : 100);
        const wledBri = Math.max(1, Math.round((bri / 100) * 255));
        _masterBriTouched = true;
        masterBri = bri;
        for (const lamp of lamps) {
            if (lamp.ip === sourceIp) continue;
            updateLamp(lamp.ip, {
                on: src.on,
                bri: bri,
                lastBri: bri,
                rgb: src.rgb,
                hue: src.hue,
                presetId: -1
            });
            sendState(lamp.ip, {
                on: src.on,
                bri: wledBri,
                seg: [{ id: 0, pal: 2, col: [src.rgb] }]
            }, false);
        }
    }

    function setSleepTimer(minutes) {
        const sec = Math.max(0, Math.round(Number(minutes) * 60));
        sleepRemainingSec = sec;
        sleepPaused = false;
        if (sec > 0) sleepTimer.start();
        else sleepTimer.stop();
    }

    function toggleSleepPause() {
        if (sleepRemainingSec <= 0) return;
        sleepPaused = !sleepPaused;
        if (sleepPaused) sleepTimer.stop();
        else sleepTimer.start();
    }

    function resetSleepTimer() {
        sleepRemainingSec = 0;
        sleepPaused = false;
        sleepTimer.stop();
    }

    function formatSleepTimer() {
        if (sleepRemainingSec <= 0) return "";
        const m = Math.floor(sleepRemainingSec / 60);
        const s = sleepRemainingSec % 60;
        return m + ":" + (s < 10 ? "0" : "") + s;
    }

    function toggleAll() {
        const turnOn = !anyOn;
        for (const lamp of lamps) {
            const restoredBri = lamp.bri > 0 ? lamp.bri : (lamp.lastBri > 0 ? lamp.lastBri : 100);
            updateLamp(lamp.ip, { on: turnOn, bri: turnOn ? restoredBri : lamp.bri, lastBri: restoredBri });
            // Send only "on" so every lamp preserves its own brightness
            sendState(lamp.ip, { on: turnOn }, false);
        }
    }

    function adjustAllBrightness(delta) {
        const step = delta > 0 ? scrollStep : -scrollStep;
        const targets = lamps.filter(l => l.online && l.on);
        if (targets.length === 0) return;
        _masterBriTouched = true;
        masterBri = Math.max(1, Math.min(100, masterBri + step));
        for (const lamp of targets) {
            const next = Math.max(1, Math.min(100, lamp.bri + step));
            setBrightness(lamp.ip, next);
        }
    }

    function addManualLamp(rawInput) {
        const entry = parseEntry(rawInput);
        if (!entry || !plugin) return false;
        // Unhide if this IP was previously hidden
        if (hiddenIps.indexOf(entry.host) !== -1) {
            _saveHiddenIps(hiddenIps.filter(x => x !== entry.host));
        }
        const raw = String(plugin.setting("lamps", "") || "");
        const kept = raw.split(/[,;\n]+/).map(s => s.trim()).filter(s => {
            const parsed = parseEntry(s);
            return parsed !== null && parsed.host !== entry.host;
        });
        kept.push(String(rawInput).trim());
        plugin.setSetting("lamps", kept.join(", "));
        syncManualLamps();
        fetchInfo(entry.host);
        fetchState(entry.host);
        fetchPresets(entry.host);
        return true;
    }

    function hideLamp(ip) {
        if (hiddenIps.indexOf(ip) === -1) {
            _saveHiddenIps(hiddenIps.concat([ip]));
        }
        if (expandedIp === ip) expandedIp = "";
        _rebuildLampIps();
    }

    function restoreHiddenLamps() {
        _saveHiddenIps([]);
        _rebuildLampIps();
        refreshAll();
    }

    function removeLamp(ip) {
        const lamp = lampMap[ip];
        if (lamp && lamp.source === "mdns") {
            hideLamp(ip);
            return;
        }
        if (!plugin) return;
        const raw = String(plugin.setting("lamps", "") || "");
        const kept = raw.split(/[,;\n]+/).map(s => s.trim()).filter(s => {
            const parsed = parseEntry(s);
            return parsed !== null && parsed.host !== ip;
        });
        plugin.setSetting("lamps", kept.join(", "));
        if (_pendingTimers[ip]) {
            _pendingTimers[ip].stop();
            _pendingTimers[ip].destroy();
            delete _pendingTimers[ip];
        }
        delete _pendingPayloads[ip];
        discoveredIps = discoveredIps.filter(x => x !== ip);
        const next = Object.assign({}, lampMap);
        delete next[ip];
        lampMap = next;
        if (expandedIp === ip) expandedIp = "";
        syncManualLamps();
        _rebuildLampIps();
    }

    function refreshAll() {
        syncManualLamps();
        if (!allowedNetwork) return;
        for (const lamp of lamps) {
            fetchState(lamp.ip);
            if (popupShown) fetchPresets(lamp.ip);
        }
    }

    function discoverMdns() {
        if (!allowedExec || !plugin || discovering) return;
        if (plugin.setting("autoDiscover", true) !== true) return;
        discovering = true;
        lastError = "";
        plugin.exec(["avahi-browse", "-r", "-p", "-t", "_wled._tcp"], (code, out, err) => {
            discovering = false;
            if (code !== 0) {
                if (code === -1) lastError = tr("avahi_missing", "avahi-browse not found");
                return;
            }
            const lines = String(out || "").split("\n");
            const found = [];
            const next = Object.assign({}, lampMap);
            for (const line of lines) {
                // Format: =;iface;IPv4;name;_wled._tcp;local;host;ip;port;txt
                if (!line.startsWith("=")) continue;
                const cols = line.split(";");
                if (cols.length < 8) continue;
                if (cols[2] !== "IPv4") continue;
                const name = cols[3] || "";
                const ip = normalizeHost(cols[7]);
                if (!ip || ip === "") continue;
                if (found.indexOf(ip) === -1) found.push(ip);
                if (!next[ip]) {
                    next[ip] = makeLamp(ip, name || ip, "", "mdns");
                }
            }
            lampMap = next;
            discoveredIps = found;
            _rebuildLampIps();
            for (const ip of found) {
                if (hiddenIps.indexOf(ip) !== -1) continue;
                fetchState(ip);
                fetchInfo(ip);
                if (popupShown) fetchPresets(ip);
            }
        }, { timeout: 6000 });
    }

    function toggleExpanded(ip) {
        if (expandedIp === ip) {
            expandedIp = "";
            return;
        }
        expandedIp = ip;
        const lamp = lampMap[ip];
        if (lamp && !lamp.presetsLoaded) fetchPresets(ip);
    }

    Component {
        id: debounceTimerComp

        Timer {
            property string targetIp: ""
            interval: 80
            repeat: false
            onTriggered: {
                const payload = root._pendingPayloads[targetIp];
                delete root._pendingPayloads[targetIp];
                if (payload) root._postState(targetIp, payload);
            }
        }
    }

    Timer {
        id: sleepTimer
        interval: 1000
        repeat: true
        onTriggered: {
            if (root.sleepPaused) return;
            if (root.sleepRemainingSec <= 1) {
                root.sleepRemainingSec = 0;
                root.sleepPaused = false;
                stop();
                for (const lamp of root.lamps) {
                    if (lamp.on) {
                        root.updateLamp(lamp.ip, { on: false });
                        root.sendState(lamp.ip, { on: false }, false);
                    }
                }
            } else {
                root.sleepRemainingSec--;
            }
        }
    }

    Timer {
        id: pollTimer
        interval: root.pollIntervalMs
        repeat: true
        running: root.watched && root.allowedNetwork && root.lamps.length > 0
        onTriggered: root.refreshAll()
    }

    Connections {
        target: root.plugin
        ignoreUnknownSignals: true
        function onSettingsChanged() {
            // Only re-poll lamps when the manual lamp list actually changed (avoid HTTP spam on UI setting tweaks)
            const currentRaw = root.plugin ? String(root.plugin.setting("lamps", "") || "") : "";
            const nextHidden = root._loadHiddenIps();
            const hiddenChanged = JSON.stringify(nextHidden) !== JSON.stringify(root.hiddenIps);
            if (hiddenChanged) {
                root.hiddenIps = nextHidden;
                root._rebuildLampIps();
            }
            if (currentRaw !== root._lastManualRaw) {
                root.syncManualLamps();
                root.refreshAll();
            }
        }
    }

    onPopupShownChanged: {
        if (popupShown) {
            refreshAll();
            if (lamps.length === 0 && allowedExec && plugin && plugin.setting("autoDiscover", true) === true) {
                discoverMdns();
            }
        }
    }

    Component.onCompleted: {
        hiddenIps = _loadHiddenIps();
        syncManualLamps();
        if (allowedNetwork) refreshAll();
        if (allowedExec && plugin && plugin.setting("autoDiscover", true) === true) {
            discoverMdns();
        }
    }

    Component.onDestruction: {
        for (const ip in _pendingTimers) {
            if (_pendingTimers[ip]) {
                _pendingTimers[ip].stop();
                _pendingTimers[ip].destroy();
            }
        }
        _pendingTimers = ({});
        _pendingPayloads = ({});
    }
}
