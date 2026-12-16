import QtQuick
import QtQuick.Layouts
import qs.config
import qs.ui

Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property bool selected: false

    signal clicked

    radius: Theme.radius
    color: root.selected || hover.hovered ? Theme.selectedFill : "transparent"

    HoverHandler {
        id: hover
    }

    TapHandler {
        onTapped: root.clicked()
    }

    RowLayout {
        spacing: Theme.spacingMd

        anchors.fill: parent
        anchors.leftMargin: Theme.spacingMd
        anchors.rightMargin: Theme.spacingMd

        Icon {
            name: root.icon
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: root.title
            textFormat: Text.PlainText // never interpret entry text as rich text
            maximumLineCount: 1
            elide: Text.ElideRight
            color: Theme.fg
            font.pixelSize: Theme.fontSizeLg
            font.family: Theme.font

            Layout.fillWidth: true
        }
    }
}
