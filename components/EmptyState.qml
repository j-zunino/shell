import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

// Centered icon/title/description used whenever the picker has nothing to show.
Item {
    id: root

    property string icon: ""
    property string title: ""
    property string description: ""

    implicitWidth: 320
    implicitHeight: column.implicitHeight

    ColumnLayout {
        id: column
        anchors.centerIn: parent
        width: root.width > 0 ? Math.min(320, root.width) : 320
        spacing: 8

        Icon {
            visible: root.icon !== ""
            name: root.icon
            size: 40
            Layout.alignment: Qt.AlignHCenter
        }

        Text {
            visible: root.title !== ""
            Layout.fillWidth: true
            text: root.title
            color: Theme.fg
            font.pixelSize: Theme.fontSizeLg
            font.family: Theme.font
            horizontalAlignment: Text.AlignHCenter
        }

        Text {
            visible: root.description !== ""
            Layout.fillWidth: true
            text: root.description
            color: Theme.muted
            font.pixelSize: Theme.fontSizeSm
            font.family: Theme.font
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
