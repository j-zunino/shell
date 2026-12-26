import QtQuick
import Quickshell
import qs.config
import qs.ui

PickerEntry {
    id: root

    property string icon: ""
    property var glyph: []
    property string title: ""
    property string subtitle: ""
    property int iconSize: PickerStyle.iconSize

    implicitHeight: {
        const contentHeight = Math.max(root.iconSize, textColumn.implicitHeight);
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
            anchors.fill: parent
            visible: root.glyph.length === 0
        }

        Glyph {
            icon: root.glyph
            size: root.iconSize
            color: Theme.fg
            anchors.fill: parent
            visible: root.glyph.length > 0
        }
    }

    Column {
        id: textColumn

        spacing: 0
        anchors.left: iconSlot.right
        anchors.leftMargin: root.padding
        anchors.right: parent.right
        anchors.rightMargin: root.padding
        anchors.verticalCenter: parent.verticalCenter

        Text {
            id: titleText

            text: root.title
            textFormat: Text.PlainText // never interpret entry text as rich text
            wrapMode: Text.NoWrap
            elide: Text.ElideRight
            color: Theme.fg
            font.pixelSize: Theme.fontSizeLg
            font.family: Theme.font

            width: textColumn.width
        }

        Text {
            id: subtitleText

            text: root.subtitle
            textFormat: Text.PlainText
            wrapMode: Text.NoWrap
            elide: Text.ElideRight
            color: Theme.muted
            font.pixelSize: Theme.fontSizeSm
            font.family: Theme.font

            width: textColumn.width
            visible: root.subtitle !== ""
        }
    }
}
