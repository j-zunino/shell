import QtQuick
import QtQuick.Layouts
import qs.config

Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool selected: false
    property bool hoverable: true
    readonly property bool hovered: hoverArea.containsMouse && root.hoverable
    signal clicked

    radius: Theme.radius
    color: root.selected ? Theme.selectedFill : root.hovered ? Theme.hoverFill : "transparent"

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }

    RowLayout {
        anchors {
            fill: parent
            leftMargin: Theme.pad
            rightMargin: Theme.pad
        }
        spacing: Theme.pad

        Icon {
            visible: root.icon !== ""
            name: root.icon
            size: 28
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: root.title
                textFormat: Text.PlainText       // never interpret entry text as rich text
                maximumLineCount: 1
                elide: Text.ElideRight
                color: Theme.fg
                font.pixelSize: Theme.fontSizeLg
                font.family: Theme.font
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.subtitle
                textFormat: Text.PlainText
                maximumLineCount: 1
                elide: Text.ElideRight
                color: Theme.opacity(Theme.fg, 0.5)
                font.pixelSize: Theme.fontSizeXs
                font.family: Theme.font
            }
        }
    }
}
