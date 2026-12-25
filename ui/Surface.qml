import Quickshell.Widgets
import QtQuick
import qs.config

ClippingRectangle {
    id: root

    default property alias content: column.data
    property alias spacing: column.spacing

    property int padding: Theme.spacingLg

    color: Theme.bg
    radius: Theme.radius
    border.color: Theme.opacity(Theme.border, Theme.borderOpacity)
    border.width: Theme.borderWidth

    implicitWidth: column.implicitWidth + (root.padding + root.border.width) * 2
    implicitHeight: column.implicitHeight + (root.padding + root.border.width) * 2

    // Swallow clicks on the popup
    MouseArea {
        anchors.fill: parent
    }

    Column {
        id: column
        spacing: 0

        anchors.fill: parent
        anchors.topMargin: root.padding
        anchors.bottomMargin: root.padding
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
    }
}
