import QtQuick
import qs.config

Rectangle {
    id: root
    property alias text: label.text

    implicitWidth: label.implicitWidth + 12
    implicitHeight: label.implicitHeight + 6

    radius: Theme.radius
    color: Theme.opacity(Theme.fg, 0.1)
    border.color: Theme.border

    Text {
        id: label
        anchors.centerIn: parent
        color: Theme.fg
        font.pixelSize: Theme.fontSizeXs
        font.family: Theme.font
    }
}
