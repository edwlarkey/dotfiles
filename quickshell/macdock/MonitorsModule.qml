import Quickshell
import QtQuick

import ".."

DockModule {
    id: root

    readonly property bool hasBacklight: Osd.hasBrightnessctl
    readonly property int brightnessPct: Osd.brightnessPct

    tip: {
        if (!hasBacklight)
            return "Monitors";
        return "Brightness " + brightnessPct + "%";
    }
    active: Monitors.open

    onClicked: Monitors.toggle()

    onWheel: event => {
        if (!hasBacklight)
            return;
        const dy = event.angleDelta.y;
        if (dy === 0)
            return;
        Osd.setBrightness(brightnessPct + (dy > 0 ? 10 : -10));
        event.accepted = true;
    }

    Image {
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        source: Quickshell.iconPath("computer", true) || ""
        sourceSize: Qt.size(width, height)
    }
}
