import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

import ".."

Scope {
    PanelWindow {
        id: win
        visible: Calendar.open
        color: "transparent"
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        WlrLayershell.namespace: "linuxplatinum-calendar"

        anchors {
            top: true
            right: true
        }
        margins {
            top: Config.bar.height
            right: 0
        }

        implicitWidth: Config.calendar.width
        implicitHeight: Config.calendar.height
        onVisibleChanged: if (visible) frame.forceActiveFocus()

        HyprlandFocusGrab {
            active: win.visible
            windows: [win]
            onCleared: {
                if (Calendar.open)
                    Calendar.close();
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
                    Calendar.close();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Left) {
                    Calendar.prevMonth();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Right) {
                    Calendar.nextMonth();
                    event.accepted = true;
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 4
                spacing: 6

                PlatinumTitleBar {
                    Layout.fillWidth: true
                    title: "Date & Time"
                    onCloseClicked: Calendar.close()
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
                        text: Time.clockTime
                        font.family: fontCharcoal.name
                        font.pixelSize: 22
                        color: Config.colors.text
                    }
                    Text {
                        Layout.fillWidth: true
                        text: Time.clockDate
                        font.family: fontCharcoal.name
                        font.pixelSize: 12
                        color: Config.colors.dim
                        elide: Text.ElideRight
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
                    spacing: 6

                    Rectangle {
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        color: prevArea.pressed ? Config.colors.accent : (prevArea.containsMouse ? Config.colors.hover : Config.colors.base)
                        border.width: 1
                        border.color: Config.colors.outline

                        Text {
                            anchors.centerIn: parent
                            text: "<"
                            font.family: fontCharcoal.name
                            font.pixelSize: 12
                            color: Config.colors.text
                        }

                        MouseArea {
                            id: prevArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Calendar.prevMonth()
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: Calendar.monthTitle
                        font.family: fontCharcoal.name
                        font.pixelSize: 13
                        color: Config.colors.text
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        color: nextArea.pressed ? Config.colors.accent : (nextArea.containsMouse ? Config.colors.hover : Config.colors.base)
                        border.width: 1
                        border.color: Config.colors.outline

                        Text {
                            anchors.centerIn: parent
                            text: ">"
                            font.family: fontCharcoal.name
                            font.pixelSize: 12
                            color: Config.colors.text
                        }

                        MouseArea {
                            id: nextArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Calendar.nextMonth()
                        }
                    }
                }

                Rectangle {
                    id: calWell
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

                    Column {
                        anchors.fill: parent
                        anchors.margins: 4
                        spacing: 0

                        Row {
                            id: weekdayRow
                            width: parent.width
                            height: 18

                            Repeater {
                                model: Calendar.weekdayLabels

                                Text {
                                    required property var modelData
                                    width: weekdayRow.width / 7
                                    height: 18
                                    text: modelData
                                    font.family: fontCharcoal.name
                                    font.pixelSize: 11
                                    color: Config.colors.dim
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                        }

                        Grid {
                            id: grid
                            width: parent.width
                            height: parent.height - 18
                            columns: 7
                            rows: 6

                            Repeater {
                                model: Calendar.cells

                                Item {
                                    required property var modelData
                                    width: grid.width / 7
                                    height: grid.height / 6

                                    Rectangle {
                                        anchors.fill: parent
                                        anchors.margins: 1
                                        color: modelData.isToday ? Config.colors.hover : "transparent"
                                        border.width: modelData.isToday ? 1 : 0
                                        border.color: Config.colors.outline
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.day
                                        font.family: fontCharcoal.name
                                        font.pixelSize: 12
                                        color: modelData.inMonth ? Config.colors.text : Config.colors.dim
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Calendar.selectCell(modelData)
                                    }
                                }
                            }
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 26
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8

                    PlatinumButton {
                        anchors.right: parent.right
                        text: "Today"
                        enabled: !Calendar.viewingToday
                        onClicked: Calendar.goToday()
                    }
                }
            }
        }
    }
}
