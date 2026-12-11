import Quickshell
import QtQuick

import ".."

DockModule {
    id: root

    tip: NightLight.enabled ? ("Night Light " + NightLight.temperature + "K") : "Night Light off"
    active: NightLight.enabled

    onClicked: NightLight.toggle()

    onWheel: event => {
        const dy = event.angleDelta.y;
        if (dy === 0)
            return;
        NightLight.nudge(dy > 0 ? 250 : -250);
        event.accepted = true;
    }

    Image {
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        source: Quickshell.iconPath(NightLight.iconName, true) || ""
        sourceSize: Qt.size(width, height)
    }
}
