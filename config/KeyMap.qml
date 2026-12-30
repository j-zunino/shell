pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var actions: ({
            accept: "accept",
            copy: "copy",
            next: "next",
            prev: "prev",
            popView: "popView",
            dismiss: "dismiss",
            close: "close"
        })
    readonly property var binds: ({
            common: {
                "Escape": root.actions.close
            },
            palette: {
                "Escape": root.actions.dismiss,
                "Enter": root.actions.accept,
                "Tab": root.actions.accept,
                "Down": root.actions.next,
                "Up": root.actions.prev,
                "Ctrl+C": root.actions.copy,
                "Ctrl+J": root.actions.next,
                "Ctrl+K": root.actions.prev
            }
        })
    readonly property var emptyBinds: ({
            palette: {
                "Backspace": root.actions.popView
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

    function lookup(scope, e, fieldEmpty = false) {
        const key = describe(e);
        const fallback = fieldEmpty ? root.emptyBinds[scope]?.[key] : undefined;
        return root.binds[scope]?.[key] ?? fallback;
    }
}
