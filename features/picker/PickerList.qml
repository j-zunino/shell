pragma ComponentBehavior: Bound

import QtQuick
import qs.ui

// Result list: renders provider entries, keeps the cursor valid, and forwards
// entry activation back to the picker.
Item {
    id: root

    property var items: []
    property alias currentIndex: list.currentIndex
    property int padding: PickerStyle.listPadding

    readonly property var currentItem: root.items[list.currentIndex] ?? null

    signal accepted(var item)

    function resetPosition() {
        list.currentIndex = 0;
        list.contentY = -root.padding;
    }

    function next() {
        list.incrementCurrentIndex();
    }

    function previous() {
        list.decrementCurrentIndex();
    }

    function clampCurrentIndex() {
        list.currentIndex = Math.min(Math.max(list.currentIndex, 0), list.count - 1);
    }

    ListView {
        id: list

        anchors.fill: parent
        topMargin: root.padding
        bottomMargin: root.padding
        leftMargin: root.padding
        rightMargin: root.padding

        clip: true
        reuseItems: true
        highlightMoveDuration: 0
        highlightRangeMode: ListView.ApplyRange
        boundsBehavior: Flickable.StopAtBounds
        preferredHighlightBegin: list.topMargin
        preferredHighlightEnd: height - list.bottomMargin

        model: root.items

        // Keep the cursor inside a list that just shrank.
        onCountChanged: root.clampCurrentIndex()

        delegate: Loader {
            id: entry

            required property var modelData
            required property int index

            readonly property bool selected: ListView.isCurrentItem

            width: {
                const view = ListView.view;
                return view.width - view.leftMargin - view.rightMargin;
            }
            height: entry.implicitHeight

            sourceComponent: entry.modelData.delegate ?? defaultItem

            Binding {
                target: entry.item
                property: "modelData"
                value: entry.modelData
                when: entry.item !== null
            }

            Binding {
                target: entry.item
                property: "selected"
                value: entry.selected
                when: entry.item !== null
            }

            Connections {
                target: entry.item

                function onClicked() {
                    list.currentIndex = entry.index;
                }

                function onActivated() {
                    root.accepted(entry.modelData);
                }
            }
        }
    }

    ScrollBar {
        target: list
    }

    Component {
        id: defaultItem

        PickerItem {
            icon: modelData.icon ?? ""
            glyph: modelData.glyph ?? []
            title: modelData.title ?? ""
        }
    }
}
