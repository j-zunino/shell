import QtQuick
import QtQuick.Layouts
import qs.config

Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property string badge: ""
    property bool selected: false
    signal clicked

    radius: Theme.radius
    color: selected ? Theme.opacity(Theme.fg, 0.08) : "transparent"

    MouseArea {
        anchors.fill: parent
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
                textFormat: Text.PlainText       // never interpret clipboard text as rich text
                maximumLineCount: 1
                elide: Text.ElideRight
                color: Theme.fg
                font.pixelSize: Theme.fontSizeSm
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

        Badge {
            visible: root.badge !== ""
            text: root.badge
            Layout.alignment: Qt.AlignVCenter
        }
    }
}
