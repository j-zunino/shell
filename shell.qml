import Quickshell
import QtQuick
import qs.features.picker
import qs.features.providers
import qs.ui

ShellRoot {
    PopupWindow {
        id: launcher
        name: "picker"
        focusTarget: picker.input
        content: [
            Picker {
                id: picker
                providers: [appsProvider, clipboardProvider, calcProvider]

                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * PickerStyle.topOffset

                onDismissed: launcher.hide()
            },
            AppsProvider {
                id: appsProvider
            },
            ClipboardProvider {
                id: clipboardProvider
            },
            CalcProvider {
                id: calcProvider
            }
        ]

        onOpened: arg => picker.text = arg
        onHidden: picker.reset()
    }
}
