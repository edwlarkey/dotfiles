import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

import ".."

Scope {
    MonitorIdentify {}

    PanelWindow {
        id: win
        visible: Monitors.open
        color: "transparent"
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        WlrLayershell.namespace: "linuxplatinum-monitors"

        anchors {
            bottom: true
            left: true
        }
        margins {
            bottom: 44
            left: 0
        }

        implicitWidth: Config.monitors.width
        implicitHeight: Config.monitors.height
        onVisibleChanged: if (visible) frame.forceActiveFocus()

        HyprlandFocusGrab {
            active: win.visible
            windows: [win]
            onCleared: {
                if (Monitors.open)
                    Monitors.close();
            }
        }

        Rectangle {
            id: frame
            anchors.fill: parent
            color: Config.colors.base
            focus: win.visible
            Bevel {}

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    Monitors.close();
                    event.accepted = true;
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 4
                spacing: 6

                PlatinumTitleBar {
                    Layout.fillWidth: true
                    title: "Monitors"
                    onCloseClicked: Monitors.close()
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Config.colors.outline
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8

                    Rectangle {
                        id: listWell
                        Layout.preferredWidth: 168
                        Layout.fillHeight: true
                        color: Config.colors.highlight
                        border.width: 1
                        border.color: Config.colors.outline

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            height: 1
                            color: Config.colors.shadow
                        }
                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: 1
                            color: Config.colors.shadow
                        }

                        ListView {
                            id: list
                            anchors.fill: parent
                            anchors.margins: 2
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            model: Monitors.monitors
                            spacing: 0

                            delegate: Item {
                                required property var modelData
                                width: list.width
                                height: 24

                                readonly property bool current: Monitors.selected && modelData.name === Monitors.selected.name

                                Rectangle {
                                    anchors.fill: parent
                                    color: rowArea.pressed ? Config.colors.accent : (current ? Config.colors.hover : (rowArea.containsMouse ? Config.colors.hover : "transparent"))
                                }

                                Text {
                                    id: checkMark
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 14
                                    text: current ? "✓" : ""
                                    font.family: fontCharcoal.name
                                    font.pixelSize: 12
                                    color: Config.colors.text
                                    horizontalAlignment: Text.AlignHCenter
                                }

                                Text {
                                    anchors.left: checkMark.right
                                    anchors.leftMargin: 4
                                    anchors.right: parent.right
                                    anchors.rightMargin: 4
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Monitors.displayTitle(modelData)
                                    font.family: fontCharcoal.name
                                    font.pixelSize: 12
                                    color: Config.colors.text
                                    elide: Text.ElideRight
                                }

                                MouseArea {
                                    id: rowArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Monitors.select(modelData.name)
                                }
                            }
                        }

                        Text {
                            visible: Monitors.monitors.length === 0
                            anchors.centerIn: parent
                            text: "No displays"
                            font.family: fontCharcoal.name
                            font.pixelSize: 12
                            color: Config.colors.dark
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 8

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: Monitors.selected ? Monitors.displayTitle(Monitors.selected) : "No displays"
                                font.family: fontCharcoal.name
                                font.pixelSize: 13
                                color: Config.colors.text
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: Monitors.selected ? Monitors.specs(Monitors.selected) : ""
                                font.family: fontCharcoal.name
                                font.pixelSize: 11
                                color: Config.colors.dim
                                elide: Text.ElideRight
                            }
                        }

                        RowLayout {
                            visible: Osd.hasBrightnessctl
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                text: "Brightness"
                                font.family: fontCharcoal.name
                                font.pixelSize: 12
                                color: Config.colors.text
                            }

                            Item {
                                id: track
                                Layout.fillWidth: true
                                Layout.preferredHeight: 14

                                Rectangle {
                                    anchors.fill: parent
                                    color: Config.colors.shadow
                                }
                                Bevel {
                                    inset: true
                                }
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    anchors.margins: 2
                                    width: Math.round((parent.width - 4) * Math.max(0, Math.min(1, Monitors.shownPct / 100)))
                                    color: Config.colors.dark
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: mouse => Monitors.applyBrightness(mouse.x, width)
                                    onPositionChanged: mouse => {
                                        if (pressed)
                                            Monitors.applyBrightness(mouse.x, width);
                                    }
                                    onReleased: Monitors.endBrightness()
                                }
                            }

                            Text {
                                Layout.preferredWidth: 36
                                text: Monitors.shownPct + "%"
                                font.family: fontCharcoal.name
                                font.pixelSize: 12
                                color: Config.colors.text
                                horizontalAlignment: Text.AlignRight
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Text {
                                text: "Scale"
                                font.family: fontCharcoal.name
                                font.pixelSize: 12
                                color: Config.colors.text
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Repeater {
                                    model: Monitors.scalePresets

                                    Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 22
                                        color: scaleArea.pressed || Monitors.isCurrentScale(modelData) ? Config.colors.accent : (scaleArea.containsMouse ? Config.colors.hover : Config.colors.base)
                                        border.width: 1
                                        border.color: Config.colors.outline

                                        Text {
                                            anchors.centerIn: parent
                                            text: Monitors.formatScale(modelData)
                                            font.family: fontCharcoal.name
                                            font.pixelSize: 12
                                            color: Config.colors.text
                                        }

                                        MouseArea {
                                            id: scaleArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: Monitors.setScale(modelData)
                                        }
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 4

                            Text {
                                text: "Arrange"
                                font.family: fontCharcoal.name
                                font.pixelSize: 12
                                color: Config.colors.dim
                                visible: !Monitors.canArrange
                            }

                            Item {
                                id: map
                                visible: Monitors.canArrange
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.minimumHeight: 88

                                readonly property var geom: {
                                    const rects = Monitors.layoutRects;
                                    let minX = Infinity;
                                    let minY = Infinity;
                                    let maxX = -Infinity;
                                    let maxY = -Infinity;
                                    for (let i = 0; i < rects.length; i++) {
                                        const r = rects[i];
                                        minX = Math.min(minX, r.x);
                                        minY = Math.min(minY, r.y);
                                        maxX = Math.max(maxX, r.x + r.w);
                                        maxY = Math.max(maxY, r.y + r.h);
                                    }
                                    const bw = Math.max(1, maxX - minX);
                                    const bh = Math.max(1, maxY - minY);
                                    const pad = 8;
                                    const aw = Math.max(1, width - pad * 2);
                                    const ah = Math.max(1, height - pad * 2);
                                    const s = Math.min(aw / bw, ah / bh);
                                    return {
                                        s: s,
                                        ox: pad + (aw - bw * s) / 2 - minX * s,
                                        oy: pad + (ah - bh * s) / 2 - minY * s
                                    };
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    color: Config.colors.shadow
                                }
                                Bevel {
                                    inset: true
                                }

                                Repeater {
                                    model: Monitors.layoutRects

                                    Rectangle {
                                        required property var modelData
                                        x: Math.round(map.geom.ox + modelData.x * map.geom.s)
                                        y: Math.round(map.geom.oy + modelData.y * map.geom.s)
                                        width: Math.max(16, Math.round(modelData.w * map.geom.s))
                                        height: Math.max(12, Math.round(modelData.h * map.geom.s))
                                        color: modelData.selected ? Config.colors.hover : Config.colors.base
                                        border.width: 1
                                        border.color: Config.colors.outline

                                        Text {
                                            anchors.centerIn: parent
                                            width: parent.width - 6
                                            text: Monitors.displayTitle({
                                                name: modelData.name
                                            })
                                            font.family: fontCharcoal.name
                                            font.pixelSize: 10
                                            color: Config.colors.text
                                            elide: Text.ElideRight
                                            horizontalAlignment: Text.AlignHCenter
                                            visible: parent.width > 40
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: Monitors.select(modelData.name)
                                        }
                                    }
                                }
                            }

                            GridLayout {
                                visible: Monitors.canArrange
                                Layout.fillWidth: true
                                columns: 2
                                rowSpacing: 4
                                columnSpacing: 4

                                Repeater {
                                    model: [
                                        {
                                            "label": "Left of",
                                            "side": "left"
                                        },
                                        {
                                            "label": "Right of",
                                            "side": "right"
                                        },
                                        {
                                            "label": "Above",
                                            "side": "above"
                                        },
                                        {
                                            "label": "Below",
                                            "side": "below"
                                        }
                                    ]

                                    Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 22
                                        color: placeArea.pressed ? Config.colors.accent : (placeArea.containsMouse ? Config.colors.hover : Config.colors.base)
                                        border.width: 1
                                        border.color: Config.colors.outline

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            font.family: fontCharcoal.name
                                            font.pixelSize: 12
                                            color: Config.colors.text
                                        }

                                        MouseArea {
                                            id: placeArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: Monitors.placeSelected(modelData.side)
                                        }
                                    }
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 26

                            PlatinumButton {
                                anchors.right: parent.right
                                text: "Identify"
                                enabled: Monitors.monitors.length > 0
                                onClicked: Monitors.identifySelected()
                            }
                        }
                    }
                }
            }
        }
    }
}
