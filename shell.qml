import Quickshell
import qs.features.picker
import qs.features.providers
import qs.ui

ShellRoot {
    PopupWindow {
        id: launcher
        namespace: "launcher"
        ipcTarget: "launcher"
        shortcut: "launcher-toggle"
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
}
