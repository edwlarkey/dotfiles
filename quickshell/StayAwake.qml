pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool enabled: false

    function toggle() {
        root.enabled = !root.enabled;
    }

    function enable() {
        root.enabled = true;
    }

    function disable() {
        root.enabled = false;
    }

    IpcHandler {
        target: "stayAwake"
        function toggle(): void {
            root.toggle();
        }
        function enable(): void {
            root.enable();
        }
        function disable(): void {
            root.disable();
        }
    }
}
