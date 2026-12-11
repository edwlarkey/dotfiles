import Quickshell
import QtQuick

import ".."

DockModule {
    id: root

    tip: "Screenshot"

    onClicked: Quickshell.execDetached(["sh", "-c", "hyprshot --mode region --output-folder \"$HOME/Pictures/screenshots\""])

    Image {
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        source: Quickshell.iconPath("applets-screenshooter", true) || ""
        sourceSize: Qt.size(width, height)
    }
}
