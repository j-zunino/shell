import QtQuick
import QtQuick.Layouts
import qs.config

Rectangle {
    id: root

    default property alias content: column.data
    property alias spacing: column.spacing

    property int padding: Theme.spacingLg
    property int topPadding: padding
    property int bottomPadding: padding
    property int leftPadding: padding
    property int rightPadding: padding

    radius: Theme.radius
    color: Theme.bg
    border.color: Theme.opacity(Theme.border, 0.5)

    implicitWidth: column.implicitWidth + leftPadding + rightPadding
    implicitHeight: column.implicitHeight + topPadding + bottomPadding

    // Swallow clicks on the popup
    MouseArea {
        anchors.fill: parent
    }

    ColumnLayout {
        id: column
        spacing: 0

        anchors.fill: parent
        anchors.topMargin: root.topPadding
        anchors.bottomMargin: root.bottomPadding
        anchors.leftMargin: root.leftPadding
        anchors.rightMargin: root.rightPadding
    }
}
