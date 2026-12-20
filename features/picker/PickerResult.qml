import QtQuick
import qs.config
import qs.ui

PickerEntry {
    id: root

    property string value: ""
    property string result: ""

    readonly property int verticalPadding: Theme.spacing4Xl

    implicitHeight: Math.max(valueText.implicitHeight, resultText.implicitHeight) + root.verticalPadding * 2

    Row {
        id: row

        anchors.fill: parent
        anchors.topMargin: root.verticalPadding
        anchors.bottomMargin: root.verticalPadding
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        spacing: root.padding

        Text {
            id: valueText

            width: (row.width - middle.width - row.spacing * 2) / 2
            height: row.height
            text: root.value
            textFormat: Text.PlainText
            wrapMode: Text.NoWrap
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: Theme.fg
            font.pixelSize: Theme.fontSize2xl
            font.family: Theme.fontMath
        }

        Item {
            id: middle

            width: glyph.width
            height: row.height

            Separator {
                vertical: true

                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
            }

            Rectangle {
                color: root.highlighted ? Theme.selectedFill : Theme.bg

                width: glyph.width
                height: glyph.height
                anchors.centerIn: parent

                Glyph {
                    id: glyph

                    icon: Icons.arrowRight
                    color: Theme.border

                    anchors.centerIn: parent
                }
            }
        }

        Text {
            id: resultText

            width: (row.width - middle.width - row.spacing * 2) / 2
            height: row.height
            text: root.result
            textFormat: Text.PlainText
            wrapMode: Text.NoWrap
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: Theme.fg
            font.pixelSize: Theme.fontSize2xl
            font.family: Theme.fontMath
        }
    }
}
