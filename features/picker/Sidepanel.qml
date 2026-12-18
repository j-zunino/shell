import QtQuick
import qs.config
import qs.ui

// Container for provider-defined sidepanel content: left separator + content slot.
Item {
    id: root

    default property alias content: body.data

    Separator {
        id: separator

        vertical: true
        width: thickness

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
