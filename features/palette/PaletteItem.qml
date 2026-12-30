import QtQuick
import Quickshell
import qs.config
import qs.ui

PaletteDelegate {
    id: root

    property string icon: ""
    property var glyph: []
    property string title: ""
    property int iconSize: PaletteStyle.iconSize

    implicitHeight: {
        const contentHeight = Math.max(root.iconSize, titleText.implicitHeight);
        return contentHeight + root.padding * 2;
    }

    Item {
        id: iconSlot

        width: root.iconSize
        height: root.iconSize
        anchors.left: parent.left
        anchors.leftMargin: root.padding
        anchors.verticalCenter: parent.verticalCenter

        Icon {
            source: root.icon ? Quickshell.iconPath(root.icon, true) : ""
            size: root.iconSize
            visible: root.glyph.length === 0
            anchors.fill: parent
        }

        Glyph {
            icon: root.glyph
            size: root.iconSize
            color: Theme.fg
            visible: root.glyph.length > 0
            anchors.fill: parent
        }
    }

    Text {
        id: titleText

        text: root.title
        textFormat: Text.PlainText // never interpret Item titles as rich text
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
