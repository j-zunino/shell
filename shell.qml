import Quickshell
import QtQuick
import qs.features.picker
import qs.features.providers
import qs.ui

ShellRoot {
    PopupWindow {
        id: launcher
        name: "launcher"
        focusTarget: picker.input
        content: [
            Picker {
                id: picker
                providers: [
                    AppsProvider {}
                ]

                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.25

                onDismissed: launcher.hide()
            }
        ]

        onOpened: arg => picker.text = arg
        onHidden: picker.reset()
    }
}
