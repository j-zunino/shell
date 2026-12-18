import QtQuick
import qs.config
import qs.ui

Item {
    id: root

    property string text: ""
    property string itemId: ""

    function reset() {
        flick.contentY = 0;
        edit.deselect();
    }

    onTextChanged: root.reset()
    onItemIdChanged: root.reset()

    Flickable {
        id: flick

        clip: true
        anchors.fill: parent
        contentWidth: width
        contentHeight: edit.height
        boundsBehavior: Flickable.StopAtBounds

        TextEdit {
            id: edit

            text: root.text

            width: flick.width
            padding: Theme.spacingMd

            textFormat: Text.PlainText
            wrapMode: TextEdit.WordWrap // Maybe no-wrap and horizontal scroll
            readOnly: true
            selectByMouse: true
            activeFocusOnPress: false

            color: Theme.fg
            selectionColor: Theme.opacity(Theme.fg, 0.2)
            selectedTextColor: Theme.fg
            font.pixelSize: Theme.fontSizeBase
            font.family: Theme.font // Other font?
        }
    }

    ScrollBar {
        target: flick
    }
}
