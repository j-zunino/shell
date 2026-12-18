import QtQuick
import qs.config
import qs.ui

Item {
    id: root

    property string value: ""
    property string result: ""

    Row {
        id: row

        anchors.fill: parent
        anchors.margins: Theme.spacingLg
        spacing: Theme.spacingLg

        Item {
            width: (row.width - middle.width - row.spacing * 2) / 2
            height: row.height

            Text {
                text: root.value
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Theme.muted
                font.pixelSize: Theme.fontSize2xl
                font.family: Theme.fontMath

                anchors.centerIn: parent
                width: parent.width
            }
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
                color: Theme.bg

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

        Item {
            width: (row.width - middle.width - row.spacing * 2) / 2
            height: row.height

            Text {
                text: root.result
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Theme.fg
                font.pixelSize: Theme.fontSize2xl
                font.family: Theme.fontMath

                anchors.centerIn: parent
                width: parent.width
            }
        }
    }
}
