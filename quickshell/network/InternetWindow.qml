import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

import ".."

Scope {
    PanelWindow {
        id: win
        visible: Network.open
        color: "transparent"
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        WlrLayershell.namespace: "linuxplatinum-network"

        anchors {
            bottom: true
            left: true
        }
        margins {
            bottom: 44
            left: 0
        }

        implicitWidth: Config.network.width
        implicitHeight: Config.network.height
        onVisibleChanged: if (visible) frame.forceActiveFocus()

        HyprlandFocusGrab {
            active: win.visible
            windows: [win]
            onCleared: {
                if (Network.open)
                    Network.close();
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
                    Network.close();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    if (Network.pendingSsid)
                        Network.joinPending();
                    event.accepted = true;
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 4
                spacing: 6

                PlatinumTitleBar {
                    Layout.fillWidth: true
                    title: "Internet"
                    onCloseClicked: Network.close()
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Config.colors.outline
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: Network.statusText
                        font.family: fontCharcoal.name
                        font.pixelSize: 13
                        color: Config.colors.text
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: Network.connected && Network.rssi !== 0
                        Layout.fillWidth: true
                        text: "Signal " + Network.rssi + " dBm"
                        font.family: fontCharcoal.name
                        font.pixelSize: 11
                        color: Config.colors.dim
                    }
                    Text {
                        visible: Network.ethernetName !== ""
                        Layout.fillWidth: true
                        text: Network.ethernetUp ? ("Ethernet · " + Network.ethernetIp) : "Ethernet · unplugged"
                        font.family: fontCharcoal.name
                        font.pixelSize: 11
                        color: Config.colors.dim
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
                    spacing: 6

                    Rectangle {
                        Layout.preferredHeight: 22
                        Layout.preferredWidth: powerLabel.implicitWidth + 16
                        color: powerArea.pressed ? Config.colors.accent : (powerArea.containsMouse ? Config.colors.hover : Config.colors.base)
                        border.width: 1
                        border.color: Config.colors.outline

                        Text {
                            id: powerLabel
                            anchors.centerIn: parent
                            text: Network.powered ? "Wi-Fi Off" : "Wi-Fi On"
                            font.family: fontCharcoal.name
                            font.pixelSize: 12
                            color: Config.colors.text
                        }

                        MouseArea {
                            id: powerArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Network.setPowered(!Network.powered)
                        }
                    }

                    Rectangle {
                        Layout.preferredHeight: 22
                        Layout.preferredWidth: scanLabel.implicitWidth + 16
                        color: scanArea.pressed ? Config.colors.accent : (scanArea.containsMouse ? Config.colors.hover : Config.colors.base)
                        border.width: 1
                        border.color: Config.colors.outline
                        opacity: Network.powered ? 1 : 0.45

                        Text {
                            id: scanLabel
                            anchors.centerIn: parent
                            text: Network.scanning ? "Scanning…" : "Scan"
                            font.family: fontCharcoal.name
                            font.pixelSize: 12
                            color: Config.colors.text
                        }

                        MouseArea {
                            id: scanArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: Network.powered
                            onClicked: Network.scan()
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        visible: Network.connected
                        Layout.preferredHeight: 22
                        Layout.preferredWidth: discLabel.implicitWidth + 16
                        color: discArea.pressed ? Config.colors.accent : (discArea.containsMouse ? Config.colors.hover : Config.colors.base)
                        border.width: 1
                        border.color: Config.colors.outline

                        Text {
                            id: discLabel
                            anchors.centerIn: parent
                            text: "Disconnect"
                            font.family: fontCharcoal.name
                            font.pixelSize: 12
                            color: Config.colors.text
                        }

                        MouseArea {
                            id: discArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Network.disconnect()
                        }
                    }
                }

                Rectangle {
                    id: listWell
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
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
                        model: Network.networks
                        spacing: 0

                        delegate: Item {
                            required property var modelData
                            width: list.width
                            height: 24

                            readonly property bool current: !!modelData.current

                            Rectangle {
                                anchors.fill: parent
                                color: rowArea.pressed ? Config.colors.accent : (rowArea.containsMouse || (Network.pendingSsid === modelData.ssid) ? Config.colors.hover : "transparent")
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
                                anchors.right: meta.left
                                anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.ssid
                                font.family: fontCharcoal.name
                                font.pixelSize: 12
                                color: Config.colors.text
                                elide: Text.ElideRight
                            }

                            Text {
                                id: meta
                                anchors.right: parent.right
                                anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                text: {
                                    const sec = modelData.security === "open" ? "Open" : "PSK";
                                    const sig = Network.signalLabel(modelData);
                                    return sig ? sec + " · " + sig : sec;
                                }
                                font.family: fontCharcoal.name
                                font.pixelSize: 11
                                color: Config.colors.dim
                            }

                            MouseArea {
                                id: rowArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Network.chooseNetwork(modelData)
                            }
                        }
                    }

                    Text {
                        visible: Network.networks.length === 0
                        anchors.centerIn: parent
                        text: Network.powered ? (Network.scanning ? "Scanning…" : "No networks") : "Wi-Fi is off"
                        font.family: fontCharcoal.name
                        font.pixelSize: 12
                        color: Config.colors.dark
                    }
                }

                ColumnLayout {
                    visible: Network.pendingSsid !== ""
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
                    spacing: 4

                    Text {
                        Layout.fillWidth: true
                        text: "Password for " + Network.pendingSsid
                        font.family: fontCharcoal.name
                        font.pixelSize: 12
                        color: Config.colors.text
                        elide: Text.ElideRight
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 22
                            color: Config.colors.highlight
                            border.width: 1
                            border.color: Config.colors.outline

                            TextInput {
                                id: passInput
                                anchors.fill: parent
                                anchors.leftMargin: 6
                                anchors.rightMargin: 6
                                verticalAlignment: TextInput.AlignVCenter
                                font.family: fontCharcoal.name
                                font.pixelSize: 12
                                color: Config.colors.text
                                echoMode: TextInput.Password
                                text: Network.passphrase
                                onTextChanged: Network.passphrase = text
                                Keys.onReturnPressed: Network.joinPending()
                            }
                        }

                        PlatinumButton {
                            text: "Join"
                            enabled: Network.passphrase.length > 0
                            onClicked: Network.joinPending()
                        }
                    }
                }
            }
        }
    }
}
