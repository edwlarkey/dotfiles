pragma Singleton

import Quickshell
import QtQuick

Singleton {
    id: root

    readonly property var now: clock.date
    readonly property string time: {
        const d = clock.date;
        if (!d)
            return "";
        return Qt.formatDateTime(d, "MMM d  h:mm");
    }
    readonly property string clockTime: {
        const d = clock.date;
        if (!d)
            return "";
        return Qt.formatDateTime(d, "h:mm AP");
    }
    readonly property string clockDate: {
        const d = clock.date;
        if (!d)
            return "";
        return Qt.formatDateTime(d, "dddd, MMMM d, yyyy");
    }

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }
}
