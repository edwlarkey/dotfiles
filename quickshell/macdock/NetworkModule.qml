import Quickshell
import QtQuick

import ".."

DockModule {
    id: root

    tip: Network.connected ? ("Wi-Fi · " + Network.ssid) : (Network.powered ? "Wi-Fi" : "Wi-Fi off")
    active: Network.open

    onClicked: Network.toggle()

    Image {
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        source: Quickshell.iconPath("preferences-system-network", true) || ""
        sourceSize: Qt.size(width, height)
    }
}
