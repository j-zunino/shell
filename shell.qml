import Quickshell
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
                onDismissed: launcher.hide()

                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.25

                providers: [
                    AppsProvider {}
                ]
            }
        ]

        onOpened: arg => picker.text = arg
        onHidden: picker.reset()
    }

    PopupWindow {
        id: panel
        name: "panel"
        focusTarget: surface

        content: [
            Popup {
                id: surface
                anchors.centerIn: parent
            }
        ]
    }
}
