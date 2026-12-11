pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    property var colors: {
        "base": "#dddddd",
        "frame": "#cccccc",
        "shade": "#999999",
        "shadow": "#999999",
        "dim": "#888888",
        "stripe": "#777777",
        "menuShadow": "#222222",
        "inactive": "#555555",
        "dark": "#404040",
        "highlight": "#ffffff",
        "hover": "#cccccc",
        "urgent": "#ff723e",
        "accent": "#bbbbbb",
        "accentTop": "#6666cc",
        "accentBody": "#333399",
        "accentBottom": "#000088",
        "text": "#000000",
        "outline": "#000000",
        "desktop": "#8c8c8c"
    }

    enum SystemPopup {
        SessionMenu,
        AppList,
        None
    }

    property bool openSettingsWindow: false
    property string version: "0.1"

    readonly property var realScreens: {
        const out = [];
        const all = Quickshell.screens;
        for (let i = 0; i < all.length; i++) {
            const s = all[i];
            if (s && s.name && s.name !== "FALLBACK")
                out.push(s);
        }
        return out;
    }

    property QtObject bar: QtObject {
        property int height: 32
        property int fontSize: 14
        property int iconSize: 18
        property int trayIconSize: 20
        property bool monochromeTrayIcons: true
        property int menuFontSize: 16
        property int menuWidth: 280
        property int menuMaxRows: 18
        property int menuIconSize: 20
        property var menuFavorites: ["firefox", "ghostty", "obsidian", "thunar"]
    }

    property QtObject notifications: QtObject {
        property int toastTimeout: 6000
        property int maxToasts: 4
        property int toastWidth: 320
        property int managerWidth: 360
        property int managerHeight: 420
    }

    property QtObject osd: QtObject {
        property int timeout: 1400
    }

    property QtObject dashboard: QtObject {
        property int width: 420
        property int height: 640
        property int fontSize: 14
    }

    property QtObject network: QtObject {
        property int width: 360
        property int height: 440
    }

    property QtObject calendar: QtObject {
        property int width: 300
        property int height: 372
    }

    property QtObject monitors: QtObject {
        property int width: 560
        property int height: 420
    }

    property QtObject scrapbook: QtObject {
        property int width: 600
        property int height: 460
        property int maxItems: 40
        property int fontSize: 13
        property bool showBinary: false
    }

    property QtObject macDock: QtObject {
        property int iconSize: 28
        property bool autoHide: true
        property var entries: [
            {"name": "Terminal", "type": "app", "command": "ghostty", "iconName": "utilities-terminal"},
            {"name": "Browser", "type": "app", "command": "firefox", "iconName": "firefox"},
            {"name": "Notes", "type": "app", "command": "obsidian", "iconName": "text-editor"},
            {"name": "Files", "type": "folder", "path": "/home/edwlarkey", "iconName": "system-file-manager"},
            {"name": "Documents", "type": "folder", "path": "/home/edwlarkey/Sync/docs", "iconName": "folder-documents"}
        ]
    }
}
