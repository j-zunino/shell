pragma Singleton

import QtQuick
import Quickshell

Singleton {
    readonly property var binds: ({
            common: {
                "Escape": "close"
            },
            palette: {
                "Escape": "back",
                "Backspace": "pop",
                "Enter": "accept",
                "Tab": "accept",
                "Down": "next",
                "Up": "prev",
                "Ctrl+C": "copy",
                "Ctrl+J": "next",
                "Ctrl+K": "prev"
            }
        })

    function keyName(e) {
        switch (e.key) {
        case Qt.Key_Escape:
            return "Escape";
        case Qt.Key_Return:
        case Qt.Key_Enter:
            return "Enter";
        case Qt.Key_Tab:
        case Qt.Key_Backtab:
            return "Tab";
        case Qt.Key_Up:
            return "Up";
        case Qt.Key_Down:
            return "Down";
        case Qt.Key_Backspace:
            return "Backspace";
        }

        return e.key >= Qt.Key_A && e.key <= Qt.Key_Z ? String.fromCharCode(e.key) : "";
    }

    function describe(e) {
        const key = keyName(e);
        if (!key) {
            return "";
        }

        return [e.modifiers & Qt.ControlModifier ? "Ctrl" : "", e.modifiers & Qt.AltModifier ? "Alt" : "", e.modifiers & Qt.ShiftModifier ? "Shift" : "", key].filter(Boolean).join("+");
    }

    function lookup(scope, e) {
        return binds[scope]?.[describe(e)];
    }
}
