import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

import ".."

PopupWindow {
    id: root
    visible: false

    property var audio: null
    property string sinkName: ""
    property var closeCallback: function () {}
    property var outputs: []

    readonly property bool muted: audio ? audio.muted : false
    readonly property real volume: audio ? audio.volume : 0
    readonly property int volumePct: Math.round(Math.max(0, Math.min(1, volume)) * 100)
    readonly property var sinks: {
        const nodes = Pipewire.nodes.values;
        const out = [];
        for (let i = 0; i < nodes.length; i++) {
            const n = nodes[i];
            if (n && n.audio && n.isSink && !n.isStream)
                out.push(n);
        }
        return out;
    }
    readonly property var sinkItems: {
        const out = [];
        const nodes = root.sinks;
        for (let i = 0; i < nodes.length; i++) {
            const n = nodes[i];
            out.push({
                kind: "sink",
                id: "sink:" + (n.id || i),
                nodeId: n.id,
                label: root.sinkLabel(n),
                current: root.isCurrent(n)
            });
        }
        return out;
    }
    readonly property var listItems: outputs.length ? outputs : sinkItems
    readonly property int rowH: 22
    readonly property int maxSinkRows: 6
    readonly property int sinkListH: Math.min(listItems.length, maxSinkRows) * rowH

    implicitWidth: 220 + 1
    implicitHeight: contentCol.implicitHeight + 20 + 1
    color: "transparent"

    PwObjectTracker {
        objects: root.sinks
    }

    function openVolume() {
        root.refreshOutputs();
        root.visible = true;
        openAnimation.start();
    }

    function closeVolume() {
        if (!root.visible)
            return;
        if (openAnimation.running)
            openAnimation.stop();
        frame.opacity = 0;
        root.visible = false;
        root.closeCallback();
    }

    function applyVolume(x, width) {
        if (!audio)
            return;
        audio.muted = false;
        audio.volume = Math.max(0, Math.min(1, x / width));
    }

    function sinkLabel(node) {
        if (!node)
            return "Output";
        return node.nickname || node.description || node.name || "Output";
    }

    function isCurrent(node) {
        if (!node)
            return false;
        const cur = Pipewire.defaultAudioSink;
        if (cur && node.id === cur.id)
            return true;
        const pref = Pipewire.preferredDefaultAudioSink;
        if (!cur && pref && node.id === pref.id)
            return true;
        return false;
    }

    function refreshOutputs() {
        cardsProc.running = false;
        cardsProc.running = true;
    }

    function bestProfile(profiles, portProfiles) {
        let best = "";
        let bestSrc = -1;
        let bestPri = -1;
        for (let i = 0; i < portProfiles.length; i++) {
            const name = portProfiles[i];
            const info = profiles[name];
            if (!info || !info.available || !(info.sinks > 0))
                continue;
            const src = info.sources || 0;
            const pri = info.priority || 0;
            if (src > bestSrc || (src === bestSrc && pri > bestPri)) {
                best = name;
                bestSrc = src;
                bestPri = pri;
            }
        }
        return best;
    }

    function parseCards(raw) {
        let cards = [];
        try {
            cards = JSON.parse(String(raw || "[]"));
        } catch (e) {
            root.outputs = [];
            return;
        }
        if (!Array.isArray(cards)) {
            root.outputs = [];
            return;
        }

        const items = [];
        const covered = [];
        for (let c = 0; c < cards.length; c++) {
            const card = cards[c];
            const cardName = card && card.name ? String(card.name) : "";
            if (!cardName)
                continue;
            const profiles = card.profiles || {};
            const ports = card.ports || {};
            const active = String(card.active_profile || "");
            let listed = false;
            const portNames = Object.keys(ports);
            for (let p = 0; p < portNames.length; p++) {
                const portName = portNames[p];
                const port = ports[portName];
                if (!port)
                    continue;
                const ptype = String(port.type || "").toLowerCase();
                if (ptype === "mic")
                    continue;
                const avail = String(port.availability || "").toLowerCase();
                if (avail.indexOf("not available") !== -1)
                    continue;
                const portProfiles = port.profiles || [];
                const profile = root.bestProfile(profiles, portProfiles);
                if (!profile)
                    continue;
                const props = port.properties || {};
                const product = String(props["device.product.name"] || "").trim();
                items.push({
                    kind: "profile",
                    id: cardName + ":" + portName,
                    label: product || port.description || portName,
                    card: cardName,
                    profile: profile,
                    current: portProfiles.indexOf(active) !== -1
                });
                listed = true;
            }
            if (listed)
                covered.push(cardName.replace(/^alsa_card\./, ""));
        }

        const nodes = root.sinks;
        for (let i = 0; i < nodes.length; i++) {
            const n = nodes[i];
            const name = String(n.name || "");
            let skip = false;
            for (let c = 0; c < covered.length; c++) {
                if (name.indexOf(covered[c]) !== -1) {
                    skip = true;
                    break;
                }
            }
            if (skip)
                continue;
            items.push({
                kind: "sink",
                id: "sink:" + (n.id || name),
                nodeId: n.id,
                label: root.sinkLabel(n),
                current: root.isCurrent(n)
            });
        }

        root.outputs = items;
    }

    function setSinkById(nodeId) {
        const nodes = Pipewire.nodes.values;
        for (let i = 0; i < nodes.length; i++) {
            const n = nodes[i];
            if (n && n.id === nodeId) {
                Pipewire.preferredDefaultAudioSink = n;
                return;
            }
        }
    }

    function setOutput(item) {
        if (!item)
            return;
        if (item.kind === "profile" && item.card && item.profile) {
            setProfileProc.command = ["pactl", "set-card-profile", item.card, item.profile];
            setProfileProc.running = false;
            setProfileProc.running = true;
            return;
        }
        if (item.kind === "sink")
            root.setSinkById(item.nodeId);
    }

    Process {
        id: cardsProc
        command: ["pactl", "--format=json", "list", "cards"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: root.parseCards(text)
        }
        onExited: function (exitCode) {
            if (exitCode !== 0)
                root.outputs = [];
        }
    }

    Process {
        id: setProfileProc
        running: false
        onExited: root.refreshOutputs()
    }

    Connections {
        target: Pipewire.nodes
        function onValuesChanged() {
            if (root.visible)
                refreshDebounce.restart();
        }
    }

    Timer {
        id: refreshDebounce
        interval: 250
        repeat: false
        onTriggered: {
            if (root.visible)
                root.refreshOutputs();
        }
    }

    EdgeShadow { opacity: frame.opacity }

    Rectangle {
        id: frame
        opacity: 0
        anchors.fill: parent
        anchors.rightMargin: 1
        anchors.bottomMargin: 1
        color: Config.colors.base
        Bevel {}

        ColumnLayout {
            id: contentCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: root.audio ? (root.sinkName || "Volume") : "No audio device"
                font.family: fontCharcoal.name
                font.pixelSize: 11
                color: Config.colors.text
                elide: Text.ElideRight
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 22
                    color: muteArea.pressed ? Config.colors.accent : (muteArea.containsMouse ? Config.colors.hover : Config.colors.base)
                    border.width: 1
                    border.color: Config.colors.dark

                    Text {
                        anchors.centerIn: parent
                        text: root.muted ? "Off" : "On"
                        font.family: fontCharcoal.name
                        font.pixelSize: 9
                        color: Config.colors.text
                    }

                    MouseArea {
                        id: muteArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        enabled: !!root.audio
                        onClicked: root.audio.muted = !root.audio.muted
                    }
                }

                Item {
                    id: track
                    Layout.fillWidth: true
                    Layout.preferredHeight: 14

                    Rectangle {
                        anchors.fill: parent
                        color: Config.colors.shadow
                    }
                    Bevel { inset: true }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.margins: 2
                        width: Math.round((parent.width - 4) * Math.max(0, Math.min(1, root.muted ? 0 : root.volume)))
                        color: root.muted ? Config.colors.shadow : Config.colors.dark
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: !!root.audio
                        cursorShape: Qt.PointingHandCursor
                        onPressed: mouse => root.applyVolume(mouse.x, width)
                        onPositionChanged: mouse => {
                            if (pressed)
                                root.applyVolume(mouse.x, width);
                        }
                    }
                }

                Text {
                    Layout.preferredWidth: 32
                    text: root.audio ? (root.muted ? "—" : root.volumePct + "%") : "—"
                    font.family: fontCharcoal.name
                    font.pixelSize: 11
                    color: Config.colors.text
                    horizontalAlignment: Text.AlignRight
                }
            }

            Column {
                visible: root.listItems.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: visible ? 7 + root.sinkListH : 0
                spacing: 0

                Item {
                    width: parent.width
                    height: 7

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: -1
                        height: 1
                        color: Config.colors.dim
                    }
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: 1
                        color: Config.colors.highlight
                    }
                }

                ListView {
                    id: sinkList
                    width: parent.width
                    height: root.sinkListH
                    model: root.listItems
                    clip: true
                    interactive: root.listItems.length > root.maxSinkRows
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Item {
                        required property var modelData
                        width: sinkList.width
                        height: root.rowH

                        Rectangle {
                            anchors.fill: parent
                            color: rowArea.pressed ? Config.colors.accent : (rowArea.containsMouse ? Config.colors.hover : "transparent")
                        }

                        Text {
                            id: checkMark
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 12
                            text: modelData.current ? "✓" : ""
                            font.family: fontCharcoal.name
                            font.pixelSize: 11
                            color: Config.colors.text
                            horizontalAlignment: Text.AlignHCenter
                        }

                        Text {
                            anchors.left: checkMark.right
                            anchors.leftMargin: 4
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label || ""
                            font.family: fontCharcoal.name
                            font.pixelSize: 11
                            color: Config.colors.text
                            elide: Text.ElideRight
                        }

                        MouseArea {
                            id: rowArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.setOutput(modelData)
                        }
                    }
                }
            }
        }

        OpacityAnimator {
            id: openAnimation
            target: frame
            from: 0
            to: 1
            duration: 140
            easing.type: Easing.OutCubic
        }
    }
}
