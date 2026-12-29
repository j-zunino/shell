import QtQuick
import qs.config
import qs.ui

Item {
    id: root

    property string text: ""
    property string itemId: ""
    property int padding: Theme.spacingMd

    function reset() {
        flick.contentY = 0;
        edit.deselect();
    }

    onTextChanged: root.reset()
    onItemIdChanged: root.reset()

    function copySelection() {
        if (edit.selectedText)
            edit.copy();
    }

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
            textFormat: Text.PlainText
            wrapMode: TextEdit.WordWrap
            readOnly: true
            selectByMouse: true
            activeFocusOnPress: false
            color: Theme.fg
            selectionColor: Theme.opacity(Theme.fg, Theme.selectionOpacity)
            selectedTextColor: Theme.fg
            font.pixelSize: Theme.fontSizeBase
            font.family: Theme.font

            width: flick.width
            padding: root.padding
        }
    }

    ScrollBar {
        target: flick
    }
}
