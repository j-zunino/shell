import QtQuick
import qs.config

// Not to be confused with a field input, this component main usage is for the picker.
TextInput {
    id: root

    property string placeholder: ""
    property string keyScope: ""

    verticalAlignment: TextInput.AlignVCenter

    font.pixelSize: Theme.fontSizeXl
    font.family: Theme.font
    color: Theme.fg
    selectionColor: Theme.opacity(Theme.fg, 0.2)

    clip: true

    signal action(string name)

    Text {
        verticalAlignment: root.verticalAlignment
        font: root.font
        text: root.placeholder
        color: Theme.opacity(Theme.fg, 0.5)
        elide: Text.ElideRight

        visible: !root.text
        anchors.fill: parent
    }

    Keys.onPressed: e => {
        const a = KeyMap.lookup(root.keyScope, e);
        if (a) {
            e.accepted = true;
            root.action(a);
        }
    }
}
