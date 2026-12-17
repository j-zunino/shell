import QtQuick
import qs.config
import qs.ui

Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property bool selected: false

    signal clicked

    radius: Theme.radius
    color: root.selected || hover.hovered ? Theme.selectedFill : "transparent"

    implicitHeight: Math.max(iconItem.implicitHeight, titleText.implicitHeight) + Theme.spacingMd * 2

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
        anchors.leftMargin: Theme.spacingMd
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
        anchors.leftMargin: Theme.spacingMd
        anchors.right: parent.right
        anchors.rightMargin: Theme.spacingMd
        anchors.verticalCenter: parent.verticalCenter
    }
}
