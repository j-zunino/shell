import Quickshell.Widgets
import QtQuick
import qs.config

ClippingRectangle {
    id: root

    default property alias content: column.data
    property alias spacing: column.spacing

    // TODO: Remove and just use margin names
    property int padding: Theme.spacingLg
    property int topPadding: padding
    property int bottomPadding: padding
    property int leftPadding: padding
    property int rightPadding: padding

    color: Theme.bg
    radius: Theme.radius
    border.color: Theme.opacity(Theme.border, 0.5)
    border.width: 1

    implicitWidth: column.implicitWidth + leftPadding + rightPadding
    implicitHeight: column.implicitHeight + topPadding + bottomPadding

    // Swallow clicks on the popup
    MouseArea {
        anchors.fill: parent
    }

    Column {
        id: column
        spacing: 0

        anchors.fill: parent
        anchors.topMargin: root.topPadding
        anchors.bottomMargin: root.bottomPadding
        anchors.leftMargin: root.leftPadding
        anchors.rightMargin: root.rightPadding
    }
}
