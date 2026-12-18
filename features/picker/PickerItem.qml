import QtQuick
import qs.config
import qs.ui

Rectangle {
    id: root

    property string icon: ""
    property var glyph: []
    property string title: ""
    property bool selected: false
    readonly property int padding: Theme.spacingSm

    signal clicked
    signal activated

    radius: Theme.radius
    color: root.selected || hover.hovered ? Theme.selectedFill : "transparent"

    implicitHeight: Math.max(iconSlot.height, titleText.implicitHeight) + root.padding * 2

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        onClicked: root.clicked()
        onDoubleClicked: root.activated()
    }

    Item {
        id: iconSlot

        width: 24
        height: 24

        anchors.left: parent.left
        anchors.leftMargin: root.padding
        anchors.verticalCenter: parent.verticalCenter

        Icon {
            anchors.fill: parent
            name: root.icon
            visible: root.glyph.length === 0
        }

        Glyph {
            anchors.fill: parent
            icon: root.glyph
            color: Theme.fg
            visible: root.glyph.length > 0
        }
    }

    Text {
        id: titleText
        text: root.title
        textFormat: Text.PlainText // never interpret entry text as rich text
        wrapMode: Text.NoWrap
        elide: Text.ElideRight
        color: Theme.fg
        font.pixelSize: Theme.fontSizeLg
        font.family: Theme.font

        anchors.left: iconSlot.right
        anchors.leftMargin: root.padding
        anchors.right: parent.right
        anchors.rightMargin: root.padding
        anchors.verticalCenter: parent.verticalCenter
    }
}
