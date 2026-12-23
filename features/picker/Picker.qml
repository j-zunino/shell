pragma ComponentBehavior: Bound

import QtQuick
import qs.ui
import qs.config

Surface {
    id: root

    padding: 0
    spacing: 0
    implicitWidth: 800

    property alias text: input.text
    property alias input: input

    property var providers: []
    property var icon: Icons.search

    readonly property string term: root.text.slice(root.provider?.prefix.length ?? 0).trim()
    readonly property var results: root.provider?.results ?? []
    readonly property bool hasItems: root.results.length > 0
    readonly property bool loading: root.provider?.loading ?? false
    readonly property bool emptyVisible: !root.loading && !root.hasItems && (root.term !== "" || !!root.provider?.emptyMessage)
    readonly property var enabledProviders: Array.from(root.providers).filter(p => p && p.enabled) // Rebuild the enabled set only when providers change, not on every keystroke.
    readonly property Provider provider: root.enabledProviders.find(p => p.prefix && root.text.startsWith(p.prefix)) ?? root.enabledProviders.find(p => !p.prefix) ?? null
    readonly property bool showSidepanel: !!root.provider?.sidepanel
    readonly property int sidepanelWidth: root.showSidepanel ? Math.round(contentArea.width * Math.max(0, Math.min(1, root.provider.sidepanelWidth))) : 0
    readonly property var currentItem: root.results[list.currentIndex] ?? null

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
        list.contentY = -contentArea.listPadding;
    }

    onProviderChanged: root.provider?.selected()
    Component.onCompleted: root.provider?.selected()

    Binding {
        target: root.provider
        property: "query"
        value: root.term
    }

    Binding {
        target: root.provider
        property: "currentItem"
        value: root.currentItem
        when: root.provider !== null
    }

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
            anchors.rightMargin: Theme.spacingMd

            onTextChanged: {
                list.currentIndex = 0;
                list.contentY = -contentArea.listPadding;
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

            icon: root.provider?.icon ?? root.icon
            color: Theme.border

            anchors.right: parent.right
            anchors.rightMargin: Theme.spacingLg
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Separator {
        id: separator

        width: parent.width

        Rectangle {
            id: indicator

            color: Theme.base04
            width: 100
            height: separator.thickness
            visible: root.loading

            anchors.verticalCenter: parent.verticalCenter

            NumberAnimation on x {
                from: -indicator.width
                to: separator.width
                duration: 800
                loops: Animation.Infinite
                running: root.loading
            }
        }
    }

    Item {
        id: contentArea

        readonly property int listPadding: Theme.spacingSm
        readonly property int listHeight: 400 + listPadding * 2

        width: parent.width
        height: listHeight

        Row {
            anchors.fill: parent
            spacing: 0

            Item {
                id: listArea

                width: contentArea.width - root.sidepanelWidth
                height: contentArea.height
                visible: width > 0

                ListView {
                    id: list

                    anchors.fill: parent

                    topMargin: contentArea.listPadding
                    bottomMargin: contentArea.listPadding
                    leftMargin: contentArea.listPadding
                    rightMargin: contentArea.listPadding

                    clip: true
                    reuseItems: true

                    highlightMoveDuration: 0
                    highlightRangeMode: ListView.ApplyRange
                    boundsBehavior: Flickable.StopAtBounds
                    preferredHighlightBegin: list.topMargin
                    preferredHighlightEnd: height - list.bottomMargin

                    // Keep the cursor inside a list that just shrank.
                    onCountChanged: list.currentIndex = Math.min(Math.max(list.currentIndex, 0), list.count - 1)

                    model: root.results
                    delegate: Loader {
                        id: entry

                        required property var modelData
                        required property int index

                        readonly property bool selected: ListView.isCurrentItem

                        width: ListView.view.width - ListView.view.leftMargin - ListView.view.rightMargin
                        height: item ? item.implicitHeight : 0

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
                                root.accept(entry.modelData);
                            }
                        }
                    }
                }

                ScrollBar {
                    target: list
                }
            }

            Sidepanel {
                id: sidepanel

                visible: root.showSidepanel && !(root.emptyVisible && root.sidepanelWidth >= contentArea.width)
                width: root.sidepanelWidth
                height: contentArea.height

                Loader {
                    anchors.fill: parent
                    active: sidepanel.visible
                    sourceComponent: root.provider?.sidepanel
                }
            }
        }

        EmptyState {
            title: "No results"
            description: root.provider?.emptyMessage || "No matches for “" + root.term + "”"
            visible: root.emptyVisible

            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            width: listArea.width > 0 ? listArea.width : parent.width
        }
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
