import Quickshell
import QtQuick
import qs.features.picker
import qs.features.providers
import qs.ui

ShellRoot {
    id: shell

    property bool appsLoaded: false
    property bool clipboardLoaded: false
    property bool clipboardSession: false

    PopupWindow {
        id: launcher
        name: "picker"
        focusTarget: picker.input
        content: [
            Picker {
                id: picker
                providers: [appsProvider.item, clipboardProvider.item]

                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.25

                onDismissed: launcher.hide()
            },
            Loader {
                id: appsProvider
                sourceComponent: AppsProvider {}
                active: shell.appsLoaded
            },
            Loader {
                id: clipboardProvider
                sourceComponent: ClipboardProvider {}
                active: shell.clipboardLoaded
                onLoaded: item.refresh()
            }
        ]

        Connections {
            target: picker

            function onTextChanged() {
                const clipboard = picker.text.startsWith("!");
                if (clipboard && !shell.clipboardSession) {
                    shell.clipboardSession = true;
                    if (shell.clipboardLoaded)
                        clipboardProvider.item?.refresh();
                    else
                        shell.clipboardLoaded = true;
                } else if (!clipboard) {
                    shell.clipboardSession = false;
                }
            }
        }

        onOpened: arg => {
            shell.appsLoaded = true;
            picker.text = arg;
        }
        onHidden: picker.reset()
    }
}
