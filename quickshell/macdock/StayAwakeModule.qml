import Quickshell
import QtQuick

import ".."

DockModule {
    id: root

    tip: StayAwake.enabled ? "Stay awake on" : "Stay awake"
    active: StayAwake.enabled

    onClicked: StayAwake.toggle()

    Image {
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        source: Quickshell.iconPath("preferences-desktop-screensaver", true) || ""
        sourceSize: Qt.size(width, height)
    }
}
