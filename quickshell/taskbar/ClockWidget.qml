import QtQuick

import ".."

MenuTitle {
    text: Time.time
    pad: 8
    fontSize: Config.bar.fontSize + 2
    active: Calendar.open
    onClicked: Calendar.toggle()
}
