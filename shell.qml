import Quickshell
import QtQuick
import qs.features.picker
import qs.features.providers
import qs.ui

ShellRoot {
    id: shell

    property bool appsLoaded: false

    PopupWindow {
        id: launcher
        name: "picker"
        focusTarget: picker.input
        content: [
            Picker {
                id: picker
                providers: [appsProvider.item]

                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.25

                onDismissed: launcher.hide()
            },
            Loader {
                id: appsProvider
                sourceComponent: AppsProvider {}
                active: shell.appsLoaded
            }
        ]


        onOpened: arg => {
            shell.appsLoaded = true;
            picker.text = arg;
        }
        onHidden: picker.reset()
    }
}
