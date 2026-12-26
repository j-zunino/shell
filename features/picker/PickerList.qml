pragma ComponentBehavior: Bound

import QtQuick
import qs.ui

Item {
    id: root

    property var items: []
    property int padding: PickerStyle.listPadding
    property var currentItem: null

    readonly property var emptyGlyph: []

    signal accepted(var item)

    function updateCurrentItem() {
        root.currentItem = root.items[list.currentIndex] ?? null;
    }

    function resetPosition() {
        list.currentIndex = 0;
        list.contentY = -root.padding;
    }

    // Keep rows stable while results change; delegates read by index so query
    // updates do not recreate list items.
    function syncRows() {
        const count = root.items?.length ?? 0;
        if (rows.count > count) {
            rows.remove(count, rows.count - count);
            return;
        }
        for (let i = rows.count; i < count; i++)
            rows.append({});
    }

    onItemsChanged: {
        root.syncRows();
        root.updateCurrentItem();
    }

    Connections {
        target: list
        function onCurrentIndexChanged() {
            root.updateCurrentItem();
        }
    }

    function next() {
        list.incrementCurrentIndex();
    }

    function previous() {
        list.decrementCurrentIndex();
    }

    ListModel {
        id: rows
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

        model: rows

        // Keep the cursor inside a list that just shrank.
        onCountChanged: {
            list.currentIndex = Math.min(
                Math.max(list.currentIndex, 0), list.count - 1);
        }

        delegate: Loader {
            id: delegate

            required property int index

            readonly property var modelData: root.items[delegate.index] ?? ({})
            readonly property bool selected: ListView.isCurrentItem

            width: {
                const view = ListView.view;
                return view.width - view.leftMargin - view.rightMargin;
            }
            height: delegate.implicitHeight

            sourceComponent: delegate.modelData.delegate ?? defaultItem

            Binding {
                target: delegate.item
                property: "modelData"
                value: delegate.modelData
                when: delegate.item !== null
            }

            Binding {
                target: delegate.item
                property: "selected"
                value: delegate.selected
                when: delegate.item !== null
            }

            Connections {
                target: delegate.item

                function onClicked() {
                    list.currentIndex = delegate.index;
                }

                function onActivated() {
                    root.accepted(delegate.modelData);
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
            glyph: modelData.glyph ?? root.emptyGlyph
            title: modelData.title ?? ""
        }
    }
}
