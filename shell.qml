import Quickshell
import QtQuick
import qs.features.palette
import qs.features.providers
import qs.ui

ShellRoot {
    PopupWindow {
        id: launcher
        name: "palette"
        focusTarget: palette.input
        content: [
            Palette {
                id: palette
                providers: [appsProvider, clipboardProvider, calcProvider]

                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * PaletteStyle.topOffset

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

        onOpened: arg => palette.text = arg
        onHidden: palette.reset()
    }
}
