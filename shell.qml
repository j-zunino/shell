import Quickshell
import QtQuick
import qs.features.palette
import qs.features.clipboard
import qs.ui

ShellRoot {
    PopupWindow {
        id: popup
        name: "palette"
        focusTarget: palette.input
        content: [
            Palette {
                id: palette
                commands: [clipboardCommand]

                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * PaletteStyle.topOffset

                onDismissed: popup.hide()
            },
            ClipboardCommand {
                id: clipboardCommand
            }
        ]

        onOpened: arg => palette.text = arg
        onHidden: palette.reset()
        onAction: name => palette.handleAction(name)
    }
}
