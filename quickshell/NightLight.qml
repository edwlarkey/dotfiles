pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool enabled: true
    property int temperature: 4500

    readonly property int minTemp: 2500
    readonly property int maxTemp: 6500
    readonly property string iconName: enabled ? "weather-clear-night" : "weather-clear"

    function toggle() {
        if (root.enabled)
            disable();
        else
            enable();
    }

    function enable() {
        root.enabled = true;
        root.applyTemp(root.temperature);
    }

    function disable() {
        root.enabled = false;
        tempProc.exec(["hyprctl", "hyprsunset", "identity"]);
    }

    function applyTemp(value) {
        const t = Math.max(root.minTemp, Math.min(root.maxTemp, Math.round(value)));
        root.temperature = t;
        root.enabled = true;
        tempProc.exec(["hyprctl", "hyprsunset", "temperature", String(t)]);
    }

    function nudge(delta) {
        root.applyTemp(root.temperature + delta);
    }

    function parseTemp(raw) {
        const n = parseInt(String(raw || "").trim(), 10);
        if (!isNaN(n) && n > 0)
            root.temperature = Math.max(root.minTemp, Math.min(root.maxTemp, n));
    }

    Process {
        id: queryProc
        command: ["hyprctl", "hyprsunset", "temperature"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.parseTemp(text)
        }
    }

    Process {
        id: tempProc
    }

    IpcHandler {
        target: "nightLight"
        function toggle(): void {
            root.toggle();
        }
        function enable(): void {
            root.enable();
        }
        function disable(): void {
            root.disable();
        }
    }
}
