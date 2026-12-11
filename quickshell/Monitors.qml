pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool open: false
    property var monitors: []
    property string selectedName: ""
    property string identifyName: ""
    property bool dragging: false
    property int dragPct: 0
    property var pendingApply: null

    readonly property var selected: {
        const list = root.monitors;
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].name === root.selectedName)
                return list[i];
        }
        return list.length ? list[0] : null;
    }
    readonly property int shownPct: root.dragging ? root.dragPct : Osd.brightnessPct
    readonly property bool canArrange: root.monitors.length > 1
    readonly property var scalePresets: {
        const base = [1, 1.25, 1.5, 2];
        const cur = root.selected ? Number(root.selected.scale) : 0;
        if (!cur)
            return base;
        for (let i = 0; i < base.length; i++) {
            if (Math.abs(base[i] - cur) < 0.02)
                return base;
        }
        const out = base.concat([Math.round(cur * 100) / 100]);
        out.sort(function (a, b) {
            return a - b;
        });
        return out;
    }
    readonly property var layoutRects: {
        const list = [];
        const mons = root.monitors;
        for (let i = 0; i < mons.length; i++) {
            const m = mons[i];
            if (!m || !m.name)
                continue;
            const scale = Number(m.scale) || 1;
            list.push({
                name: m.name,
                x: Number(m.x) || 0,
                y: Number(m.y) || 0,
                w: Math.max(1, Math.round((Number(m.width) || 1) / scale)),
                h: Math.max(1, Math.round((Number(m.height) || 1) / scale)),
                selected: m.name === (root.selected ? root.selected.name : "")
            });
        }
        return list;
    }

    function toggle() {
        if (root.open)
            close();
        else
            show();
    }

    function show() {
        root.open = true;
        root.refresh();
    }

    function close() {
        root.open = false;
        root.identifyName = "";
        identifyTimer.stop();
    }

    function select(name) {
        root.selectedName = name || "";
    }

    function displayTitle(m) {
        if (!m)
            return "Display";
        const name = String(m.name || "");
        if (/^(eDP|LVDS|DSI)-/i.test(name))
            return "Built-in LCD";
        const desc = String(m.description || "").trim();
        if (desc && desc !== name)
            return desc;
        return name || "Display";
    }

    function specs(m) {
        if (!m)
            return "";
        const hz = Math.round(Number(m.refreshRate) || 0);
        return m.width + " × " + m.height + (hz ? " @ " + hz + "Hz" : "");
    }

    function formatScale(value) {
        const n = Number(value);
        if (isNaN(n))
            return "1";
        if (Math.abs(n - Math.round(n)) < 0.001)
            return String(Math.round(n));
        return String(Math.round(n * 100) / 100);
    }

    function isCurrentScale(value) {
        if (!root.selected)
            return false;
        return Math.abs(Number(root.selected.scale) - Number(value)) < 0.02;
    }

    function modeString(m) {
        const w = Number(m.width) || 0;
        const h = Number(m.height) || 0;
        const rr = Number(m.refreshRate) || 0;
        const modes = m.availableModes || [];
        let best = "";
        let bestDiff = Infinity;
        for (let i = 0; i < modes.length; i++) {
            const raw = String(modes[i] || "");
            const match = raw.match(/^(\d+)x(\d+)@([0-9.]+)Hz$/i);
            if (!match)
                continue;
            if (parseInt(match[1], 10) !== w || parseInt(match[2], 10) !== h)
                continue;
            const diff = Math.abs(parseFloat(match[3]) - rr);
            if (diff < bestDiff) {
                bestDiff = diff;
                best = match[1] + "x" + match[2] + "@" + match[3];
            }
        }
        if (best)
            return best;
        if (w && h && rr)
            return w + "x" + h + "@" + rr.toFixed(2);
        if (w && h)
            return w + "x" + h;
        return "preferred";
    }

    function luaQuote(value) {
        return '"' + String(value).replace(/\\/g, "\\\\").replace(/"/g, '\\"') + '"';
    }

    function buildMonitorLua(m, x, y, scale) {
        const parts = [
            "output = " + root.luaQuote(m.name),
            "mode = " + root.luaQuote(root.modeString(m)),
            "position = " + root.luaQuote(Math.round(x) + "x" + Math.round(y)),
            "scale = " + root.formatScale(scale)
        ];
        const transform = Number(m.transform) || 0;
        if (transform)
            parts.push("transform = " + transform);
        if (m.vrr)
            parts.push("vrr = 1");
        if (m.mirrorOf && m.mirrorOf !== "none")
            parts.push("mirror = " + root.luaQuote(m.mirrorOf));
        return "hl.monitor({ " + parts.join(", ") + " })";
    }

    function parseMonitors(raw) {
        let list = [];
        try {
            list = JSON.parse(String(raw || "[]"));
        } catch (e) {
            root.monitors = [];
            return;
        }
        if (!Array.isArray(list)) {
            root.monitors = [];
            return;
        }
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const m = list[i];
            if (!m || !m.name || m.disabled)
                continue;
            out.push(m);
        }
        root.monitors = out;
        if (!out.some(function (m) {
            return m.name === root.selectedName;
        })) {
            const focused = out.find(function (m) {
                return m.focused;
            });
            root.selectedName = focused ? focused.name : (out[0] ? out[0].name : "");
        }
    }

    function refresh() {
        monitorsProc.running = false;
        monitorsProc.running = true;
    }

    function runApply(command) {
        if (applyProc.running) {
            root.pendingApply = command;
            return;
        }
        root.pendingApply = null;
        applyProc.exec(command);
    }

    function applyMonitors(luaCalls) {
        if (!luaCalls.length)
            return;
        root.runApply(["hyprctl", "eval", luaCalls.join("; ")]);
    }

    function setScale(scale) {
        const m = root.selected;
        if (!m || root.isCurrentScale(scale))
            return;
        root.applyMonitors([root.buildMonitorLua(m, m.x, m.y, scale)]);
    }

    function placeSelected(side) {
        const rects = root.layoutRects;
        if (rects.length < 2 || !root.selected)
            return;
        const name = root.selected.name;
        let sel = null;
        const others = [];
        for (let i = 0; i < rects.length; i++) {
            if (rects[i].name === name)
                sel = Object.assign({}, rects[i]);
            else
                others.push(rects[i]);
        }
        if (!sel || !others.length)
            return;

        let minX = Infinity;
        let minY = Infinity;
        let maxX = -Infinity;
        let maxY = -Infinity;
        for (let i = 0; i < others.length; i++) {
            const o = others[i];
            minX = Math.min(minX, o.x);
            minY = Math.min(minY, o.y);
            maxX = Math.max(maxX, o.x + o.w);
            maxY = Math.max(maxY, o.y + o.h);
        }

        if (side === "left") {
            sel.x = minX - sel.w;
            sel.y = minY;
        } else if (side === "right") {
            sel.x = maxX;
            sel.y = minY;
        } else if (side === "above") {
            sel.x = minX;
            sel.y = minY - sel.h;
        } else if (side === "below") {
            sel.x = minX;
            sel.y = maxY;
        } else {
            return;
        }

        const placed = others.concat([sel]);
        let ox = Infinity;
        let oy = Infinity;
        for (let i = 0; i < placed.length; i++) {
            ox = Math.min(ox, placed[i].x);
            oy = Math.min(oy, placed[i].y);
        }
        const byName = {};
        for (let i = 0; i < placed.length; i++) {
            byName[placed[i].name] = {
                x: placed[i].x - ox,
                y: placed[i].y - oy
            };
        }

        const calls = [];
        const mons = root.monitors;
        for (let i = 0; i < mons.length; i++) {
            const m = mons[i];
            const pos = byName[m.name];
            if (!pos)
                continue;
            calls.push(root.buildMonitorLua(m, pos.x, pos.y, m.scale));
        }
        root.applyMonitors(calls);
    }

    function applyBrightness(x, width) {
        const pct = Math.max(1, Math.min(100, Math.round((x / Math.max(1, width)) * 100)));
        root.dragPct = pct;
        root.dragging = true;
        brightnessDebounce.restart();
    }

    function endBrightness() {
        brightnessDebounce.stop();
        root.dragging = false;
        Osd.setBrightness(root.dragPct);
    }

    function identifySelected() {
        if (!root.selected)
            return;
        root.identifyName = root.selected.name;
        identifyTimer.restart();
    }

    Process {
        id: monitorsProc
        command: ["hyprctl", "-j", "monitors"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: root.parseMonitors(text)
        }
        onExited: function (exitCode) {
            if (exitCode !== 0)
                root.monitors = [];
        }
    }

    Process {
        id: applyProc
        running: false
        onExited: {
            root.refresh();
            if (root.pendingApply) {
                const cmd = root.pendingApply;
                root.pendingApply = null;
                Qt.callLater(function () {
                    applyProc.exec(cmd);
                });
            }
        }
    }

    Timer {
        id: brightnessDebounce
        interval: 80
        repeat: false
        onTriggered: {
            if (root.dragging)
                Osd.setBrightness(root.dragPct);
        }
    }

    Timer {
        id: identifyTimer
        interval: 1600
        repeat: false
        onTriggered: root.identifyName = ""
    }

    Timer {
        interval: 2000
        running: root.open
        repeat: true
        onTriggered: {
            if (root.open && !applyProc.running)
                root.refresh();
        }
    }

    IpcHandler {
        target: "monitors"
        function toggle(): void {
            root.toggle();
        }
        function open(): void {
            root.show();
        }
        function close(): void {
            root.close();
        }
    }
}
