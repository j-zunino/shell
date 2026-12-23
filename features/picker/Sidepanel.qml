import QtQuick
import qs.ui

// Left divider plus the provider sidepanel content slot.
Item {
    id: root

    default property alias content: body.data

    Separator {
        id: separator

        vertical: true

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
    }

    Item {
        id: body

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: separator.right
        anchors.right: parent.right
    }
}
