import QtQuick
import QtQuick.Layouts
import qs.config

Rectangle {
    id: root
    radius: Theme.radius
    color: root.selected ? Theme.selectedFill : root.hovered ? Theme.selectedFill : "transparent"

    signal clicked

    property string icon: ""
    property string title: ""
    property bool selected: false
    property bool hoverable: true

    readonly property bool hovered: hoverArea.containsMouse && root.hoverable

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: root.hoverable
        onClicked: root.clicked()
    }

    RowLayout {
        spacing: Theme.pad

        anchors {
            fill: parent
            leftMargin: Theme.pad
            rightMargin: Theme.pad
        }

        Icon {
            visible: root.icon !== ""
            name: root.icon
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            Layout.fillWidth: true
            text: root.title
            textFormat: Text.PlainText // never interpret entry text as rich text
            maximumLineCount: 1
            elide: Text.ElideRight
            color: Theme.fg
            font.pixelSize: Theme.fontSizeLg
            font.family: Theme.font
        }
    }
}
