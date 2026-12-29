import QtQuick
import qs.config
import qs.ui

Item {
    id: root

    property string placeholder: ""
    property var icon: Icons.search
    property int padding: Theme.spacingLg
    property alias input: field
    property alias text: field.text

    signal action(string name)

    implicitHeight: {
        const contentHeight = Math.max(field.implicitHeight, glyph.implicitHeight);
        return contentHeight + root.padding * 2;
    }

    Input {
        id: field

        placeholder: root.placeholder
        keyScope: "palette"

        anchors.left: parent.left
        anchors.right: glyph.left
        anchors.leftMargin: root.padding
        anchors.rightMargin: Theme.spacingMd
        anchors.verticalCenter: parent.verticalCenter

        onAction: name => root.action(name)
        onEmptyBackspace: root.action("pop")
    }

    Glyph {
        id: glyph

        icon: root.icon
        color: Theme.border

        anchors.right: parent.right
        anchors.rightMargin: root.padding
        anchors.verticalCenter: parent.verticalCenter
    }
}
