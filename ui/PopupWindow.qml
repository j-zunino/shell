pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: root

    default property alias content: contentContainer.data // Allows placing child items directly inside the custom popup

    property string namespace: "popup"
    property string ipcTarget: ""
    property string shortcut: ""
    property Item focusTarget: null
    property string argument: ""
    property bool closeOnBackdropClick: true

    signal opened(string argument)
    signal hidden

    visible: false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: root.namespace
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    function show(arg = "") {
        root.argument = arg;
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
                    keyScope.forceActiveFocus();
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
        id: keyScope
        anchors.fill: parent

        Item {
            id: contentContainer
            anchors.fill: parent
        }
    }

    Loader {
        active: root.ipcTarget !== ""
        sourceComponent: IpcHandler {
            target: root.ipcTarget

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
        active: root.shortcut !== ""
        sourceComponent: GlobalShortcut {
            name: root.shortcut
            onPressed: root.toggle()
        }
    }
}
