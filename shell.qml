import Quickshell
import QtQuick
import qs.features.picker
import qs.features.providers
import qs.config
import qs.ui

ShellRoot {
    PopupWindow {
        id: launcher
        name: "picker"
        focusTarget: picker.input
        content: [
            Picker {
                id: picker
                modes: [
                    {
                        id: "default",
                        prefix: "",
                        placeholder: "Search anything…",
                        icon: null,
                        sources: [appsSource, commandsSource, volumeSource],
                        emptyMessage: ""
                    },
                    {
                        id: "clipboard",
                        prefix: "!",
                        placeholder: "Search clipboard…",
                        icon: Icons.clip,
                        sources: [clipboardSource],
                        emptyMessage: ""
                    },
                    {
                        id: "calculator",
                        prefix: "=",
                        placeholder: "Calculate…",
                        icon: Icons.calc,
                        sources: [calcSource],
                        emptyMessage: ""
                    }
                ]

                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * PickerStyle.topOffset

                onDismissed: launcher.hide()
            },
            AppsSource {
                id: appsSource
            },
            CommandsSource {
                id: commandsSource
            },
            VolumeSource {
                id: volumeSource
            },
            ClipboardSource {
                id: clipboardSource
            },
            CalcSource {
                id: calcSource
            }
        ]

        onOpened: arg => picker.text = arg
        onHidden: picker.reset()
    }
}
