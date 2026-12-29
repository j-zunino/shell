import QtQuick
import qs.config

Rectangle {
    id: root

    property var modelData: ({})
    property bool selected: false
    property int padding: Theme.spacingSm

    radius: Theme.cornerRadius({
        outer: Theme.radius,
        margin: PaletteStyle.listPadding
    })
    color: root.highlighted ? Theme.selectedFill : "transparent"

    readonly property bool highlighted: root.selected || hover.hovered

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
