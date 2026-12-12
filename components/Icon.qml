import QtQuick
import Quickshell

Item {
    id: root
    // theme icon name or absolute path
    property string name: ""
    property int size: 24

    implicitWidth: size
    implicitHeight: size

    Image {
        anchors.fill: parent
        asynchronous: true
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(root.size, root.size)
        source: !root.name ? "" : root.name.startsWith("/") ? "file://" + root.name : Quickshell.iconPath(root.name, true)
    }
}
