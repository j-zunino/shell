import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.ui

PanelWindow {
    id: win

    property list<Provider> providers

    readonly property Provider provider: {
        const on = Array.from(providers).filter(p => p.enabled);
        return on.find(p => p.prefix && panel.text.startsWith(p.prefix)) ?? on.find(p => !p.prefix) ?? null;
    }
    readonly property string term: panel.text.slice(provider?.prefix.length ?? 0).trim()

    visible: false
    color: "transparent"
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
        panel.focusInput()

    function show(prefix) {
        panel.text = prefix;
        visible = true;
    }
    function hide() {
        visible = false;
        panel.text = "";
    }
    function toggle() {
        visible ? hide() : show("");
    }

    Binding {
        target: win.provider
        property: "query"
        value: win.term
    }
    Binding {
        target: win.provider
        property: "active"
        value: true
        when: win.visible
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
        id: panel
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.25
        term: win.term
        placeholder: win.provider?.placeholder ?? ""
        items: win.provider?.results ?? []
        emptyIcon: win.provider?.icon ?? ""
        hints: [
            {
                keys: ["↑", "↓"],
                label: "navigate"
            },
            {
                keys: ["↵"],
                label: win.provider?.actionLabel ?? "open"
            },
            {
                keys: ["esc"],
                label: "close"
            }
        ]
        onAccepted: item => {
            const source = win.provider; // hide() clears the text, which can switch provider
            win.hide();
            source.activated(item);
        }
        onDismissed: win.hide()
    }
}
