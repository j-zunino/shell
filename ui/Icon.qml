pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config

Item {
    id: root

    property string name: "" // theme icon name or absolute path
    property int size: 24

    property Component fallback: Component {
        Rectangle {
            anchors.fill: parent
            radius: root.size / 4
            color: Theme.opacity(Theme.border, 0.4)
        }
    }

    implicitWidth: size
    implicitHeight: size

    Image {
        id: image
        anchors.fill: parent
        asynchronous: true
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(root.size, root.size)
        source: !root.name ? "" : root.name.startsWith("/") ? "file://" + root.name : Quickshell.iconPath(root.name, true)
    }

    Loader {
        anchors.fill: parent
        sourceComponent: root.fallback
        active: image.status !== Image.Ready && image.status !== Image.Loading
    }
}
