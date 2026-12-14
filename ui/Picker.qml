import QtQuick
import QtQuick.Layouts
import qs.config

Rectangle {
    id: root

    property var items: []
    property string placeholder: ""
    property string term: ""
    property alias text: input.text
    property string emptyIcon: ""
    property var hints: []

    property int index: 0
    readonly property var current: items[index] ?? null
    readonly property bool hasBody: items.length > 0 || term.trim() !== ""

    property int listWidth: 600
    readonly property real listMargin: Theme.spacingLg / 2
    readonly property real contentInset: listMargin + Theme.pad

    signal accepted(var item)
    signal dismissed

    function focusInput() {
        input.forceActiveFocus();
        list.resetHover();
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
    onTextChanged: {
        index = 0;
        list.resetHover();
    }
    onItemsChanged: if (index >= items.length)
        index = Math.max(0, items.length - 1)

    implicitWidth: root.listWidth
    implicitHeight: column.implicitHeight
    radius: Theme.radius
    color: Theme.bg

    ColumnLayout {
        id: column
        anchors.fill: parent
        spacing: 0

        Item {
            implicitHeight: input.height
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacingLg
            Layout.bottomMargin: Theme.spacingMd
            Layout.leftMargin: root.contentInset
            Layout.rightMargin: root.contentInset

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

        Separator {
            visible: root.hasBody
            Layout.fillWidth: true
            Layout.leftMargin: root.contentInset
            Layout.rightMargin: root.contentInset
        }

        PickerList {
            id: list
            Layout.fillWidth: true
            Layout.leftMargin: root.listMargin
            Layout.rightMargin: root.listMargin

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

        Separator {
            visible: root.hasBody
            Layout.fillWidth: true
        }

        PickerFooter {
            Layout.fillWidth: true
            visible: root.hasBody
            hints: root.hints
            count: root.items.length
        }
    }
}
