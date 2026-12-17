pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets

import qs.ui
import qs.config

ClippingWrapperRectangle {
    id: root

    property alias text: input.text
    property alias input: input

    readonly property string term: root.text.slice(root.provider?.prefix.length ?? 0).trim()
    readonly property var results: root.provider?.results ?? []
    readonly property bool hasItems: root.results.length > 0

    property list<Provider> providers: []
    readonly property var enabledProviders: Array.from(root.providers).filter(p => p.enabled) // Rebuild the enabled set only when providers change, not on every keystroke.
    readonly property Provider provider: root.enabledProviders.find(p => p.prefix && root.text.startsWith(p.prefix)) ?? root.enabledProviders.find(p => !p.prefix) ?? null

    signal dismissed

    function accept(item) {
        if (!item)
            return;
        const provider = root.provider;
        root.dismissed();
        provider?.activated(item);
    }

    function reset() {
        text = "";
        list.currentIndex = 0;
        list.contentY = -list.padding;
    }

    implicitWidth: 600
    implicitHeight: column.implicitHeight

    radius: Theme.radius
    margin: 0

    color: Theme.bg

    border.color: Theme.opacity(Theme.border, 0.5)
    border.width: 1

    Binding {
        target: root.provider
        property: "query"
        value: root.term
    }

    Column {
        id: column
        width: parent.width
        spacing: 0

        Item {
            id: inputRow
            width: parent.width
            height: Math.max(input.implicitHeight, searchIcon.implicitHeight) + Theme.spacingLg * 2

            Input {
                id: input
                placeholder: root.provider?.placeholder ?? ""
                keyScope: "picker"

                anchors.left: parent.left
                anchors.right: searchIcon.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Theme.spacingLg

                onTextChanged: {
                    list.currentIndex = 0;
                    list.contentY = -list.padding;
                }

                onAction: name => {
                    if (name === "accept")
                        root.accept(root.results[list.currentIndex] ?? null);
                    if (name === "next")
                        list.incrementCurrentIndex();
                    if (name === "prev")
                        list.decrementCurrentIndex();
                }
            }

            Glyph {
                id: searchIcon
                icon: Icons.search
                color: Theme.border

                anchors.right: parent.right
                anchors.rightMargin: Theme.spacingLg
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Separator {
            width: parent.width
            visible: root.hasItems || root.term !== ""
        }

        ListView {
            id: list
            readonly property int padding: Theme.spacingSm

            width: parent.width
            height: 400 + list.padding

            clip: true
            reuseItems: true
            visible: root.hasItems

            topMargin: list.padding
            bottomMargin: list.padding
            leftMargin: list.padding
            rightMargin: list.padding

            highlightRangeMode: ListView.ApplyRange
            preferredHighlightBegin: list.padding
            preferredHighlightEnd: height - list.padding

            highlightMoveDuration: 0
            boundsBehavior: Flickable.StopAtBounds
            model: root.results

            // Keep the cursor inside a list that just shrank.
            onCountChanged: list.currentIndex = Math.min(Math.max(list.currentIndex, 0), list.count - 1)

            delegate: PickerItem {
                required property var modelData

                width: ListView.view.width - ListView.view.leftMargin - ListView.view.rightMargin
                height: implicitHeight

                icon: modelData.icon ?? ""
                title: modelData.title
                selected: ListView.isCurrentItem

                onClicked: root.accept(modelData)
            }

            // TODO: Dragging, hover, show only when needed, clips at the bottom
            Rectangle {
                width: 4
                radius: width / 2
                color: Theme.opacity(Theme.border, 0.5)
                visible: list.visibleArea.heightRatio < 0.999
                x: list.width - width - 2
                y: Math.min(list.height - height, list.visibleArea.yPosition * list.height)
                height: Math.max(24, list.visibleArea.heightRatio * list.height)
            }
        }

        EmptyState {
            width: parent.width
            height: 400 + list.padding

            title: "No results"
            description: "No matches for “" + root.term + "”"
            visible: root.term !== "" && !root.hasItems
        }
    }
}
