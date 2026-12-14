import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

Rectangle {
    id: root

    property var items: []
    property string placeholder: ""
    property string term: text
    property alias text: input.text
    property int maxListHeight: 480
    property string emptyIcon: ""
    property var hints: []

    property int index: 0
    readonly property var current: items[index] ?? null

    readonly property string status: items.length > 0 ? "" : term.trim() !== "" ? "No results" : ""
    readonly property bool hasBody: items.length > 0 || status !== ""
    readonly property int bodyHeight: items.length > 0 ? Math.min(items.length * list.rowHeight, maxListHeight) : 140
    readonly property int hintHeight: hasBody && hints.length > 0 ? 34 : 0
    readonly property int listWidth: 600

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
    implicitHeight: hasBody ? Theme.pad + searchRow.height + Theme.pad + sep.height + 4 + bodyHeight + 4 + hintHeight : Theme.pad * 2 + searchRow.height
    radius: Theme.radius
    color: Theme.bg

    MouseArea {
        anchors.fill: parent
    }   // swallow clicks

    RowLayout {
        id: searchRow
        z: 10
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            margins: Theme.pad
        }
        spacing: Theme.pad

        Input {
            id: input
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            placeholder: root.placeholder
            keyScope: "picker"
            onAction: name => root.handle(name)
        }
    }

    Separator {
        id: sep
        visible: root.hasBody
        anchors {
            top: searchRow.bottom
            topMargin: Theme.pad
            left: parent.left
            right: parent.right
        }
    }

    Item {
        id: bodyArea
        visible: root.hasBody
        anchors {
            top: sep.bottom
            topMargin: 5
            left: parent.left
            leftMargin: 4
            right: parent.right
            rightMargin: 4
        }
        height: root.bodyHeight

        PickerList {
            id: list
            visible: root.items.length > 0
            anchors {
                top: parent.top
                bottom: parent.bottom
                left: parent.left
            }
            width: root.listWidth - 8
            model: root.items
            selectedIndex: root.index
            onActivated: i => {
                root.index = i;
                root.handle("accept");
            }
        }

        EmptyState {
            visible: root.items.length === 0 && root.status !== ""
            anchors.fill: parent
            icon: root.emptyIcon
            title: root.status
            description: root.term.trim() !== "" ? "No matches for “" + root.term.trim() + "”" : "Type to search"
        }
    }

    Item {
        id: footer
        visible: root.hintHeight > 0
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: root.hintHeight

        Separator {
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
            }
        }

        RowLayout {
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                leftMargin: Theme.pad
                rightMargin: Theme.pad
                topMargin: 6
            }
            spacing: 14

            Repeater {
                model: root.hints

                delegate: RowLayout {
                    required property var modelData

                    spacing: 6

                    KeyHint {
                        tokens: modelData.keys
                    }

                    Text {
                        text: modelData.label
                        color: Theme.muted
                        font.pixelSize: Theme.fontSizeXs
                        font.family: Theme.font
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }
        }
    }
}
