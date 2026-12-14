import QtQuick
import QtQuick.Layouts
import qs.config

Rectangle {
    id: root

    default property alias content: column.data
    property alias spacing: column.spacing

    property int padding: Theme.pad
    property int topPadding: padding
    property int bottomPadding: padding
    property int leftPadding: padding
    property int rightPadding: padding

    implicitWidth: column.implicitWidth + leftPadding + rightPadding
    implicitHeight: column.implicitHeight + topPadding + bottomPadding
    radius: Theme.radius
    color: Theme.bg
    border.color: Theme.opacity(Theme.border, 0.5)

    // Swallow clicks on the popup
    MouseArea {
        anchors.fill: parent
    }

    ColumnLayout {
        id: column
        spacing: 0

        anchors {
            fill: parent
            topMargin: root.topPadding
            bottomMargin: root.bottomPadding
            leftMargin: root.leftPadding
            rightMargin: root.rightPadding
        }
    }
}
