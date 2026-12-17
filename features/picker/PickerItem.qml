import QtQuick
import qs.config
import qs.ui

Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property bool selected: false
    readonly property int padding: Theme.spacingSm

    signal clicked

    radius: Theme.radius
    color: root.selected || hover.hovered ? Theme.selectedFill : "transparent"

    implicitHeight: Math.max(iconItem.implicitHeight, titleText.implicitHeight) + root.padding * 2

    HoverHandler {
        id: hover
    }

    TapHandler {
        onTapped: root.clicked()
    }

    Icon {
        id: iconItem
        name: root.icon

        anchors.left: parent.left
        anchors.leftMargin: root.padding
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        id: titleText
        text: root.title
        textFormat: Text.PlainText // never interpret entry text as rich text
        wrapMode: Text.WordWrap
        color: Theme.fg
        font.pixelSize: Theme.fontSizeLg
        font.family: Theme.font

        anchors.left: iconItem.right
        anchors.leftMargin: root.padding
        anchors.right: parent.right
        anchors.rightMargin: root.padding
        anchors.verticalCenter: parent.verticalCenter
    }
}
