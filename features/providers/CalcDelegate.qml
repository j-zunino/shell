pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.features.palette
import qs.ui

PaletteDelegate {
    id: root

    property string value: ""
    property string result: ""
    property int verticalPadding: Theme.spacing4Xl

    implicitHeight: {
        const contentHeight = Math.max(
            valueText.implicitHeight, resultText.implicitHeight);
        return contentHeight + root.verticalPadding * 2;
    }

    component MathText: Text {
        textFormat: Text.PlainText
        wrapMode: Text.NoWrap
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: Theme.fg
        font.pixelSize: Theme.fontSize2xl
        font.family: Theme.fontMath

        width: (row.width - middle.width - row.spacing * 2) / 2
        height: row.height
    }

    Row {
        id: row

        spacing: root.padding
        anchors.fill: parent
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding

        MathText {
            id: valueText

            text: root.value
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

        MathText {
            id: resultText

            text: root.result
        }
    }
}
