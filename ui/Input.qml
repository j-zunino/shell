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
        const action = KeyMap.lookup(root.keyScope, e, root.text === "");
        if (action) {
            e.accepted = true;
            root.action(action);
        }
    }
}
