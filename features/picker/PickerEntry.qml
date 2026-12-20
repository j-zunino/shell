import QtQuick
import qs.config

Rectangle {
    id: root

    property var modelData: ({})
    property bool selected: false
    readonly property bool highlighted: root.selected || hover.hovered
    readonly property int padding: Theme.spacingSm

    signal clicked
    signal activated

    radius: Theme.radius
    color: root.highlighted ? Theme.selectedFill : "transparent"

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        onClicked: root.clicked()
        onDoubleClicked: root.activated()
    }
}
