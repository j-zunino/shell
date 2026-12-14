import QtQuick
import QtQuick.Layouts
import qs.config

Surface {
    id: root

    property var items: []
    property string placeholder: ""
    property string term: ""
    property alias text: input.text
    property string emptyIcon: ""

    property int index: 0
    readonly property var current: items[index] ?? null
    readonly property bool hasBody: items.length > 0 || term.trim() !== ""

    property int listWidth: 600

    padding: Theme.spacingLg / 2
    topPadding: Theme.spacingLg
    spacing: Theme.spacingMd

    signal accepted(var item)
    signal dismissed

    function focusInput() {
        input.forceActiveFocus();
        list.resetHover();
    }

    function handle(name) {
        const n = items.length;
        switch (name) {
        case "next":
            if (n)
                index = (index + 1) % n;
            break;
        case "prev":
            if (n)
                index = (index - 1 + n) % n;
            break;
        case "accept":
            if (current)
                accepted(current);
            break;
        case "close":
            dismissed();
            break;
        }
    }

    // typing resets to the top result
    onTextChanged: {
        index = 0;
        list.resetHover();
    }
    onItemsChanged: if (index >= items.length)
        index = Math.max(0, items.length - 1)

    implicitWidth: root.listWidth

    Item {
        implicitHeight: input.height
        Layout.fillWidth: true
        Layout.leftMargin: Theme.pad
        Layout.rightMargin: Theme.pad

        Input {
            id: input
            anchors {
                left: parent.left
                right: parent.right
            }
            placeholder: root.placeholder
            keyScope: "picker"
            onAction: name => root.handle(name)
        }
    }

    PickerList {
        id: list
        Layout.fillWidth: true

        visible: root.hasBody
        model: root.items
        selectedIndex: root.index
        term: root.term
        emptyIcon: root.emptyIcon
        onActivated: i => {
            root.index = i;
            root.handle("accept");
        }
    }
}
