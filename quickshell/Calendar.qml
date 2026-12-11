pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool open: false
    property int viewYear: 1970
    property int viewMonth: 0

    readonly property var weekdayLabels: ["S", "M", "T", "W", "T", "F", "S"]
    readonly property string monthTitle: Qt.formatDateTime(new Date(viewYear, viewMonth, 1), "MMMM yyyy")
    readonly property bool viewingToday: {
        const d = Time.now;
        if (!d)
            return false;
        return d.getFullYear() === root.viewYear && d.getMonth() === root.viewMonth;
    }
    readonly property var cells: {
        const today = Time.now;
        const year = root.viewYear;
        const month = root.viewMonth;
        const firstDow = new Date(year, month, 1).getDay();
        const daysInMonth = new Date(year, month + 1, 0).getDate();
        const prevDays = new Date(year, month, 0).getDate();
        const out = [];
        for (let i = 0; i < 42; i++) {
            const dayNum = i - firstDow + 1;
            let day = dayNum;
            let y = year;
            let m = month;
            let inMonth = true;
            if (dayNum < 1) {
                day = prevDays + dayNum;
                m = month - 1;
                if (m < 0) {
                    m = 11;
                    y--;
                }
                inMonth = false;
            } else if (dayNum > daysInMonth) {
                day = dayNum - daysInMonth;
                m = month + 1;
                if (m > 11) {
                    m = 0;
                    y++;
                }
                inMonth = false;
            }
            const isToday = !!(today && today.getFullYear() === y && today.getMonth() === m && today.getDate() === day);
            out.push({
                day: day,
                year: y,
                month: m,
                inMonth: inMonth,
                isToday: isToday
            });
        }
        return out;
    }

    function toggle() {
        if (root.open)
            close();
        else
            show();
    }

    function show() {
        root.syncToToday();
        root.open = true;
    }

    function close() {
        root.open = false;
    }

    function syncToToday() {
        const d = Time.now;
        if (!d)
            return;
        root.viewYear = d.getFullYear();
        root.viewMonth = d.getMonth();
    }

    function prevMonth() {
        if (root.viewMonth === 0) {
            root.viewMonth = 11;
            root.viewYear--;
        } else {
            root.viewMonth--;
        }
    }

    function nextMonth() {
        if (root.viewMonth === 11) {
            root.viewMonth = 0;
            root.viewYear++;
        } else {
            root.viewMonth++;
        }
    }

    function goToday() {
        root.syncToToday();
    }

    function selectCell(cell) {
        if (!cell)
            return;
        root.viewYear = cell.year;
        root.viewMonth = cell.month;
    }

    IpcHandler {
        target: "calendar"
        function toggle(): void {
            root.toggle();
        }
        function open(): void {
            root.show();
        }
        function close(): void {
            root.close();
        }
    }
}
