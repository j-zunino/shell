pragma ComponentBehavior: Bound

import QtQuick
import qs.config

Item {
    id: root

    property string name: "" // theme icon name or absolute path
    property int size: 24
    property Component fallback: Component {
        Rectangle {
            radius: root.size / 4
            color: Theme.opacity(Theme.border, 0.4)

            anchors.fill: parent
        }
    }

    implicitWidth: size
    implicitHeight: size

    Image {
        id: image
        anchors.fill: parent
        sourceSize: Qt.size(root.size, root.size)

        smooth: false
        mipmap: false
        asynchronous: true
        fillMode: Image.PreserveAspectFit
        source: !root.name ? "" : root.name.startsWith("/") ? "file://" + root.name : IconCache.path(root.name)
    }

    Loader {
        anchors.fill: parent
        sourceComponent: root.fallback
        active: image.status !== Image.Ready && image.status !== Image.Loading
    }
}
