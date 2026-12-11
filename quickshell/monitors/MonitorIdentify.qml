import Quickshell
import Quickshell.Wayland
import QtQuick

import ".."

Scope {
    id: root

    Variants {
        model: Config.realScreens

        PanelWindow {
            id: hud
            required property var modelData
            screen: modelData
            visible: Monitors.identifyName !== "" && modelData.name === Monitors.identifyName
            color: "transparent"
            exclusiveZone: 0
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "linuxplatinum-identify"

            readonly property int hudW: 180
            readonly property int hudH: 56

            anchors {
                top: true
                left: true
            }
            margins {
                top: Math.max(0, Math.round(((modelData.height || 0) - hudH) / 2))
                left: Math.max(0, Math.round(((modelData.width || 0) - hudW) / 2))
            }

            implicitWidth: hudW
            implicitHeight: hudH

            Rectangle {
                anchors.fill: parent
                color: Config.colors.base
                Bevel {}

                Column {
                    anchors.centerIn: parent
                    spacing: 2
                    width: parent.width - 16

                    Text {
                        width: parent.width
                        text: "Monitor"
                        font.family: fontCharcoal.name
                        font.pixelSize: 11
                        color: Config.colors.dim
                        horizontalAlignment: Text.AlignHCenter
                    }
                    Text {
                        width: parent.width
                        text: hud.modelData.name || ""
                        font.family: fontCharcoal.name
                        font.pixelSize: 13
                        color: Config.colors.text
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
