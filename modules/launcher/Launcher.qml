import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland          // remove if you're not on Hyprland
import qs.components

PanelWindow {
    id: win
    visible: false
    color: "transparent"
    // Quickshell defaults to one screen; follow the monitor Hyprland has focused
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onVisibleChanged: if (visible)
        picker.focusInput()

    function show(prefix) {
        picker.text = prefix;
        visible = true;
    }
    function hide() {
        visible = false;
        picker.text = "";
    }
    function toggle() {
        visible ? hide() : show("");
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void {
            win.toggle();
        }
        function open(prefix: string): void {
            win.show(prefix);
        }
        function close(): void {
            win.hide();
        }
    }

    GlobalShortcut {
        name: "launcher-toggle"
        onPressed: win.toggle()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: win.hide()
    }

    Picker {
        id: picker
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.2
        placeholder: Modes.placeholder
        term: Modes.termOf(picker.text)
        items: Modes.resolve(picker.text)
        emptyIcon: Modes.iconOf(picker.text)
        hints: Modes.hintsOf()
        onAccepted: item => {
            win.hide();
            item.run();
        }
        onDismissed: win.hide()
    }
}
