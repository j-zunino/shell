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
            Apps {
                id: apps
            },
            Commands {
                id: commands
                commands: [clipboardCommand]
            },
            CalcFallback {
                id: calculator
            },
            Palette {
                id: palette
                sources: [apps, commands, calculator]

                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * PaletteStyle.topOffset

                onDismissed: popup.hide()
            },
            ClipboardCommand {
                id: clipboardCommand
            }
        ]

        onOpened: arg => {
            palette.text = arg;
            palette.enter();
        }
        onHidden: palette.reset()
        onAction: name => palette.handleAction(name)
    }
}
