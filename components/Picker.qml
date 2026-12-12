import QtQuick
import qs.config

Rectangle {
    id: root

    property var items: []
    property string placeholder: ""
    property bool loading: false
    property alias text: input.text
    property int maxListHeight: 480

    property int index: 0
    readonly property var current: items[index] ?? null

    readonly property string status: items.length > 0 ? "" : loading ? "Loading…" : text.trim() !== "" ? "No results" : ""
    readonly property bool hasBody: items.length > 0 || status !== ""
    readonly property int bodyHeight: items.length > 0 ? Math.min(items.length * list.rowHeight, maxListHeight) : list.rowHeight

    signal accepted(var item)
    signal dismissed

    function focusInput() {
        input.forceActiveFocus();
    }

    // single entry point for every action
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
    onTextChanged: index = 0

    implicitWidth: 600
    implicitHeight: hasBody ? Theme.pad + input.height + Theme.pad + sep.height + 4 + bodyHeight + 4 : Theme.pad * 2 + input.height
    radius: Theme.radius
    color: Theme.bg

    MouseArea {
        anchors.fill: parent
    }   // swallow clicks

    Input {
        id: input
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            margins: Theme.pad
        }
        placeholder: root.placeholder
        keyScope: "picker"
        onAction: name => root.handle(name)
    }

    Separator {
        id: sep
        visible: root.hasBody
        anchors {
            top: input.bottom
            topMargin: Theme.pad
            left: parent.left
            right: parent.right
        }
    }

    PickerList {
        id: list
        visible: root.items.length > 0
        anchors {
            top: sep.bottom
            topMargin: 4
            bottom: parent.bottom
            bottomMargin: 4
            left: parent.left
            leftMargin: 4
            right: parent.right
            rightMargin: 4
        }
        model: root.items
        selectedIndex: root.index
        onActivated: i => {
            root.index = i;
            root.handle("accept");
        }
    }

    Text {
        visible: root.items.length === 0 && root.status !== ""
        anchors {
            top: sep.bottom
            topMargin: 4 + (list.rowHeight - implicitHeight) / 2
            left: parent.left
            leftMargin: Theme.pad
        }
        text: root.status
        color: Theme.opacity(Theme.fg, 0.5)
        font.pixelSize: Theme.fontSizeSm
        font.family: Theme.font
    }
}
