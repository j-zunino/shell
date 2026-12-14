pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config

ColumnLayout {
    id: root

    property var hints: []
    property int count: -1

    readonly property bool hasContent: root.hints.length > 0 || root.count >= 0

    spacing: 0

    RowLayout {
        visible: root.hasContent
        Layout.fillWidth: true
        Layout.margins: Theme.pad
        spacing: Theme.spacingLg

        Repeater {
            model: root.hints

            delegate: RowLayout {
                id: hint
                required property var modelData

                spacing: Theme.spacingSm

                KeyHint {
                    tokens: hint.modelData.keys
                }

                Text {
                    text: hint.modelData.label
                    color: Theme.muted
                    font.pixelSize: Theme.fontSizeXs
                    font.family: Theme.font
                }
            }
        }

        Item {
            Layout.fillWidth: true
        }

        Text {
            visible: root.count >= 0
            text: root.count >= 0 ? root.count + " items" : ""
            color: Theme.muted
            font.pixelSize: Theme.fontSizeXs
            font.family: Theme.font
        }
    }
}
