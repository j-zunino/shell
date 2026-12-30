import QtQuick
import qs.config

Rectangle {
    id: root

    property var modelData: ({})
    property bool selected: false
    property int padding: Theme.spacingSm

    readonly property bool highlighted: root.selected || hover.hovered

    radius: Theme.cornerRadius({
        outer: Theme.radius,
        margin: PaletteStyle.listPadding
    })
    color: root.highlighted ? Theme.selectedFill : "transparent"

    signal clicked
    signal activated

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
