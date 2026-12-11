pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool open: false
    property string iface: "wlan0"
    property bool powered: false
    property string state: ""
    property string ssid: ""
    property string ip: ""
    property int rssi: 0
    property bool scanning: false
    property var networks: []
    property var known: []
    property string ethernetName: ""
    property string ethernetState: ""
    property string ethernetIp: ""
    property string pendingSsid: ""
    property string passphrase: ""
    property string statusText: "Checking…"
    property bool busy: false

    readonly property bool connected: state === "connected" && ssid !== ""
    readonly property bool ethernetUp: ethernetState === "up" && ethernetIp !== ""
    readonly property var knownSet: {
        const m = {};
        const list = root.known;
        for (let i = 0; i < list.length; i++)
            m[list[i]] = true;
        return m;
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
        root.scan();
    }

    function close() {
        root.open = false;
        root.pendingSsid = "";
        root.passphrase = "";
    }

    function stripAnsi(s) {
        return String(s || "").replace(/\u001b\[[0-9;]*[A-Za-z]/g, "");
    }

    function refresh() {
        dumpProc.running = false;
        dumpProc.running = true;
    }

    function scan() {
        if (!root.iface || !root.powered)
            return;
        root.scanning = true;
        scanProc.exec(["iwctl", "--dont-ask", "station", root.iface, "scan"]);
    }

    function setPowered(on) {
        if (!root.iface)
            return;
        root.busy = true;
        actionProc.exec(["iwctl", "--dont-ask", "device", root.iface, "set-property", "Powered", on ? "on" : "off"]);
    }

    function disconnect() {
        if (!root.iface)
            return;
        root.busy = true;
        actionProc.exec(["iwctl", "--dont-ask", "station", root.iface, "disconnect"]);
    }

    function needsPassphrase(ssid, security) {
        if (root.knownSet[ssid])
            return false;
        return String(security || "") === "psk" || String(security || "") === "8021x";
    }

    function chooseNetwork(item) {
        if (!item || !item.ssid)
            return;
        if (item.current) {
            root.disconnect();
            return;
        }
        if (root.needsPassphrase(item.ssid, item.security)) {
            root.pendingSsid = item.ssid;
            root.passphrase = "";
            return;
        }
        root.pendingSsid = "";
        root.connectSsid(item.ssid, "");
    }

    function joinPending() {
        if (!root.pendingSsid)
            return;
        root.connectSsid(root.pendingSsid, root.passphrase);
    }

    function connectSsid(ssid, pass) {
        if (!root.iface || !ssid)
            return;
        root.busy = true;
        root.statusText = "Connecting to " + ssid + "…";
        const cmd = ["iwctl", "--dont-ask"];
        if (pass)
            cmd.push("--passphrase", pass);
        cmd.push("station", root.iface, "connect", ssid);
        actionProc.exec(cmd);
    }

    function parseDump(raw) {
        const text = root.stripAnsi(raw);
        const parts = text.split("###");
        let device = "";
        let station = "";
        let nets = "";
        let known = "";
        let addr = "";
        for (let i = 0; i < parts.length; i++) {
            const block = parts[i];
            if (block.indexOf("DEVICE") === 0)
                device = block;
            else if (block.indexOf("STATION") === 0)
                station = block;
            else if (block.indexOf("NETS") === 0)
                nets = block;
            else if (block.indexOf("KNOWN") === 0)
                known = block;
            else if (block.indexOf("ADDR") === 0)
                addr = block;
        }
        root.parseDevices(device);
        root.parseStation(station);
        root.parseNetworks(nets);
        root.parseKnown(known);
        root.parseAddr(addr);
        root.updateStatus();
    }

    function parseDevices(raw) {
        const lines = String(raw || "").split("\n");
        let iface = "";
        let powered = false;
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            if (line.indexOf("Name") !== -1 && line.indexOf("Powered") !== -1)
                continue;
            const m = line.match(/^\s*(\S+)\s+\S+\s+(on|off)\s+\S+\s+(\S+)/i);
            if (!m)
                continue;
            if (m[3].toLowerCase() === "station" || m[1].indexOf("wl") === 0) {
                iface = m[1];
                powered = m[2].toLowerCase() === "on";
                break;
            }
        }
        if (iface)
            root.iface = iface;
        root.powered = powered;
        if (!powered) {
            root.state = "off";
            root.ssid = "";
            root.ip = "";
            root.rssi = 0;
            root.networks = [];
        }
    }

    function kv(raw, key) {
        const lines = String(raw || "").split("\n");
        const want = key.toLowerCase();
        for (let i = 0; i < lines.length; i++) {
            const s = lines[i].replace(/^\s*\*\s+/, "").trim();
            if (s.toLowerCase().indexOf(want) !== 0)
                continue;
            const rest = s.slice(key.length).trim();
            if (rest)
                return rest;
        }
        return "";
    }

    function parseStation(raw) {
        if (!raw || !root.powered)
            return;
        root.state = root.kv(raw, "State").toLowerCase();
        root.ssid = root.kv(raw, "Connected network");
        root.ip = root.kv(raw, "IPv4 address");
        const rssi = root.kv(raw, "RSSI");
        const n = parseInt(rssi, 10);
        root.rssi = isNaN(n) ? 0 : n;
    }

    function parseNetworks(raw) {
        const lines = String(raw || "").split("\n");
        const out = [];
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            const m = line.match(/^\s*(>?)\s*(.+?)\s+(psk|open|8021x)\s+(\*+)\s*$/i);
            if (!m)
                continue;
            const name = m[2].trim();
            if (!name || name.toLowerCase() === "network name")
                continue;
            out.push({
                ssid: name,
                security: m[3].toLowerCase(),
                bars: m[4].replace(/[^*]/g, "").length,
                current: m[1] === ">"
            });
        }
        root.networks = out;
    }

    function parseKnown(raw) {
        const lines = String(raw || "").split("\n");
        const out = [];
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            const m = line.match(/^\s*(.+?)\s+(psk|open|8021x)\b/i);
            if (!m)
                continue;
            const name = m[1].trim();
            if (!name || name.toLowerCase() === "name")
                continue;
            out.push(name);
        }
        root.known = out;
    }

    function parseAddr(raw) {
        const lines = String(raw || "").split("\n");
        let ethName = "";
        let ethState = "down";
        let ethIp = "";
        for (let i = 0; i < lines.length; i++) {
            const parts = lines[i].trim().split(/\s+/);
            if (parts.length < 2)
                continue;
            const name = parts[0];
            if (!name || name === "lo" || name === root.iface || name.indexOf("wl") === 0)
                continue;
            ethName = name;
            ethState = String(parts[1] || "").toLowerCase();
            const ip = (parts[2] || "").split("/")[0];
            if (ip && ip.indexOf(":") === -1)
                ethIp = ip;
            break;
        }
        root.ethernetName = ethName;
        root.ethernetState = ethState;
        root.ethernetIp = ethIp;
    }

    function updateStatus() {
        if (root.busy)
            return;
        if (!root.powered) {
            root.statusText = "Wi-Fi off";
            return;
        }
        if (root.connected)
            root.statusText = root.ssid + (root.ip ? " · " + root.ip : "");
        else if (root.state)
            root.statusText = root.state.charAt(0).toUpperCase() + root.state.slice(1);
        else
            root.statusText = "Wi-Fi on";
    }

    function signalLabel(item) {
        const n = item && item.bars ? item.bars : 0;
        if (n >= 4)
            return "Excellent";
        if (n === 3)
            return "Good";
        if (n === 2)
            return "OK";
        if (n === 1)
            return "Weak";
        return "";
    }

    Process {
        id: dumpProc
        command: ["sh", "-c", "echo '###DEVICE'; iwctl --dont-ask device list; echo '###STATION'; iwctl --dont-ask station \"" + root.iface + "\" show; echo '###NETS'; iwctl --dont-ask station \"" + root.iface + "\" get-networks; echo '###KNOWN'; iwctl --dont-ask known-networks list; echo '###ADDR'; ip -br addr"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: root.parseDump(text)
        }
    }

    Process {
        id: scanProc
        onExited: scanWait.restart()
    }

    Process {
        id: actionProc
        stdout: StdioCollector {
            onStreamFinished: {
                const t = root.stripAnsi(text).trim();
                if (t)
                    root.statusText = t.split("\n").pop();
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                const t = root.stripAnsi(text).trim();
                if (t)
                    root.statusText = t.split("\n").pop();
            }
        }
        onExited: function (exitCode) {
            root.busy = false;
            if (exitCode === 0) {
                root.pendingSsid = "";
                root.passphrase = "";
            }
            root.refresh();
        }
    }

    Timer {
        id: scanWait
        interval: 1800
        repeat: false
        onTriggered: {
            root.scanning = false;
            root.refresh();
        }
    }

    Timer {
        interval: root.open ? 4000 : 15000
        running: true
        repeat: true
        onTriggered: {
            if (!root.busy)
                root.refresh();
        }
    }

    Component.onCompleted: root.refresh()

    IpcHandler {
        target: "network"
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
