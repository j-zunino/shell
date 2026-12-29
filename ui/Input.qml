pragma ComponentBehavior: Bound
import QtQuick
import qs.config

TextInput {
    id: root

    property string placeholder: ""
    property string keyScope: ""

    verticalAlignment: TextInput.AlignVCenter

    font.pixelSize: Theme.fontSizeXl
    font.family: Theme.font
    color: Theme.fg
    selectionColor: Theme.opacity(Theme.fg, Theme.selectionOpacity)

    signal action(string name)

    cursorDelegate: Rectangle {
        width: 2
        color: Theme.accent
        x: root.cursorRectangle.x
        y: root.cursorRectangle.y
        height: root.cursorRectangle.height
        visible: root.activeFocus
    }

    Text {
        verticalAlignment: root.verticalAlignment
        font: root.font
        text: root.placeholder
        color: Theme.opacity(Theme.fg, Theme.borderOpacity)
        elide: Text.ElideRight

        visible: !root.text
        anchors.fill: parent
    }

    Keys.onPressed: e => {
        // Backspace edits the text while there is text; the key bind only
        // applies when the field is empty.
        if (e.key === Qt.Key_Backspace && root.text !== "")
            return;
        const a = KeyMap.lookup(root.keyScope, e);
        if (a) {
            e.accepted = true;
            root.action(a);
        }
    }
}
