pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.config

PanelWindow {
    id: root

    property alias content: scope.data // Places supplied children inside the focus scope

    property string name: "popup"
    property string keyScope: "" // Defaults to name; "common" always applies
    property Item focusTarget: null
    property string argument: ""
    property bool closeOnBackdropClick: true

    visible: false
    color: "transparent"

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: root.name
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    signal opened(string argument)
    signal hidden
    signal action(string name)

    function show(arg = "") {
        root.argument = arg;
        if (root.visible)
            root.opened(arg);
        else
            root.visible = true;
    }

    function hide() {
        if (!root.visible)
            return;
        root.visible = false;
        root.argument = "";
    }

    function toggle() {
        root.visible ? root.hide() : root.show();
    }

    onVisibleChanged: {
        if (root.visible) {
            Qt.callLater(() => {
                if (!root.visible)
                    return;
                if (root.focusTarget && root.focusTarget.visible)
                    root.focusTarget.forceActiveFocus();
                else
                    scope.forceActiveFocus();
            });

            root.opened(root.argument);
        } else {
            root.hidden();
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.closeOnBackdropClick
        onClicked: root.hide()
    }

    FocusScope {
        id: scope
        anchors.fill: parent

        Keys.onPressed: e => {
            const action = KeyMap.lookup(root.keyScope || root.name, e) ||
                KeyMap.lookup("common", e);
            if (!action)
                return;

            e.accepted = true;
            if (action === KeyMap.actions.close)
                root.hide();
            else
                root.action(action);
        }
    }

    Loader {
        active: root.name !== ""
        sourceComponent: IpcHandler {
            target: root.name

            function toggle(): void {
                root.toggle();
            }
            function open(arg: string): void {
                root.show(arg);
            }
            function close(): void {
                root.hide();
            }
        }
    }

    Loader {
        active: root.name !== ""
        sourceComponent: GlobalShortcut {
            name: root.name
            onPressed: root.toggle()
        }
    }
}
