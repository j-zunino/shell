import QtQuick
import QtQuick.Layouts
import qs.config

Item {
    id: root

    property string title: ""
    property string description: ""

    readonly property int maxWidth: 320

    implicitWidth: maxWidth
    implicitHeight: column.implicitHeight

    ColumnLayout {
        id: column
        anchors.centerIn: parent
        width: Math.min(root.maxWidth, root.width || root.maxWidth)
        spacing: Theme.spacingMd

        // TODO: Wrap text
        Text {
            visible: root.title !== ""
            Layout.fillWidth: true
            text: root.title
            color: Theme.fg
            font.pixelSize: Theme.fontSizeLg
            font.family: Theme.font
            horizontalAlignment: Text.AlignHCenter
        }

        Text {
            visible: root.description !== ""
            Layout.fillWidth: true
            text: root.description
            color: Theme.muted
            font.pixelSize: Theme.fontSizeSm
            font.family: Theme.font
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
