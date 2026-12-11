import Quickshell
import QtQuick

import ".."

DockModule {
    id: root

    tip: Notifications.dnd ? "Do Not Disturb on" : "Do Not Disturb"
    active: Notifications.dnd

    onClicked: Notifications.dnd = !Notifications.dnd

    Image {
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        source: Quickshell.iconPath(Notifications.dnd ? "notifications" : "preferences-desktop-notification-bell", true) || ""
        sourceSize: Qt.size(width, height)
    }
}
