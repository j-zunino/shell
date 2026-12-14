pragma ComponentBehavior: Bound

import QtQuick
import qs.config

// Keycap hints, e.g. tokens: ["Ctrl", "T"] renders two capsules.
Item {
    id: root

    property var tokens: []
    property bool keycaps: true
    property int keycapSize: 20
    property color contentColor: Theme.muted

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Row {
        id: row
        spacing: 4

        Repeater {
            model: root.tokens

            delegate: Item {
                id: token
                required property var modelData

                readonly property string label: modelData ?? ""
                readonly property bool compact: label.length <= 2

                implicitWidth: root.keycaps ? Math.max(compact ? implicitHeight : 0, text.implicitWidth + (compact ? 10 : 12)) : text.implicitWidth
                implicitHeight: root.keycapSize

                Rectangle {
                    visible: root.keycaps
                    anchors.fill: parent
                    radius: 5
                    color: Theme.opacity(root.contentColor, 0.08)
                    border.width: 1
                    border.color: Theme.opacity(root.contentColor, 0.14)
                }

                Text {
                    id: text
                    anchors.centerIn: parent
                    text: token.label
                    color: root.contentColor
                    font.pixelSize: Theme.fontSizeXs
                    font.family: Theme.font
                    font.weight: Font.Medium
                }
            }
        }
    }
}
