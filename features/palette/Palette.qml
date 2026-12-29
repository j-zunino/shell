pragma ComponentBehavior: Bound

import QtQuick
import qs.ui
import qs.config

Surface {
    id: root

    property alias text: inputRow.text
    property alias input: inputRow.input
    property var providers: []

    padding: 0
    spacing: 0
    implicitWidth: PaletteStyle.width

    readonly property string term: {
        const prefixLength = root.provider?.prefix.length ?? 0;
        return root.text.slice(prefixLength).trim();
    }
    readonly property var results: root.provider?.results ?? []
    readonly property bool hasItems: root.results.length > 0
    readonly property bool loading: root.provider?.loading ?? false
    readonly property bool emptyVisible: {
        if (root.loading || root.hasItems)
            return false;
        return root.term !== "" || !!root.provider?.emptyMessage;
    }
    readonly property var enabledProviders: {
        // Rebuild only when providers change, not on every keystroke.
        return Array.from(root.providers).filter(p => p && p.enabled);
    }
    readonly property Provider provider: root.selectProvider(root.text)
    readonly property bool showSidepanel: !!root.provider?.sidepanel && root.hasItems
    readonly property int sidepanelWidth: {
        if (!root.showSidepanel)
            return 0;
        const ratio = Math.max(0, Math.min(1, root.provider.sidepanelWidth));
        return Math.round(contentArea.width * ratio);
    }
    readonly property int listWidth: Math.max(0, contentArea.width - root.sidepanelWidth)
    readonly property var currentItem: listArea.currentItem

    signal dismissed

    function accept(item) {
        if (!item)
            return;
        const provider = root.provider;
        root.dismissed();
        provider?.activated(item);
    }

    function reset() {
        root.text = "";
        listArea.resetPosition();
    }

    // Longest matching prefix wins so providers can share initial characters.
    function selectProvider(text) {
        let best = null;
        for (const candidate of root.enabledProviders) {
            if (!candidate.prefix || !text.startsWith(candidate.prefix))
                continue;
            if (!best || candidate.prefix.length > best.prefix.length)
                best = candidate;
        }
        if (best)
            return best;
        return root.enabledProviders.find(candidate => !candidate.prefix) ?? null;
    }

    function handleAction(name) {
        if (name === "accept") {
            root.accept(root.currentItem);
            return;
        }
        if (name === "copy") {
            if (root.input.selectedText)
                root.input.copy();
            else
                previewLoader.item?.copySelection?.();
            return;
        }
        if (name === "next") {
            listArea.next();
            return;
        }
        if (name === "prev")
            listArea.previous();
    }

    onTextChanged: listArea.resetPosition()
    onProviderChanged: root.provider?.entered()
    Component.onCompleted: root.provider?.entered()

    Binding {
        target: root.provider
        property: "query"
        value: root.term
        when: root.provider !== null
    }

    Binding {
        target: root.provider
        property: "currentItem"
        value: root.currentItem
        when: root.provider !== null
    }

    PaletteInput {
        id: inputRow

        placeholder: root.provider?.placeholder ?? ""
        icon: root.provider?.icon ?? Icons.search
        width: parent.width

        onAction: name => root.handleAction(name)
    }

    Separator {
        id: separator

        width: parent.width

        Rectangle {
            id: indicator

            color: Theme.muted
            width: PaletteStyle.indicatorWidth
            height: separator.thickness
            visible: root.loading
            anchors.verticalCenter: parent.verticalCenter

            XAnimator on x {
                from: -indicator.width
                to: separator.width
                duration: PaletteStyle.indicatorDuration
                loops: Animation.Infinite
                running: root.loading
            }
        }
    }

    Item {
        id: contentArea

        width: parent.width
        height: PaletteStyle.listHeight + PaletteStyle.listPadding * 2

        Row {
            anchors.fill: parent
            spacing: 0

            PaletteList {
                id: listArea

                items: root.results
                width: root.listWidth
                height: contentArea.height
                visible: !root.emptyVisible && root.listWidth > 0

                onAccepted: item => root.accept(item)
            }

            Item {
                id: sidepanel

                width: root.sidepanelWidth
                height: contentArea.height
                visible: root.showSidepanel && root.sidepanelWidth > 0

                Separator {
                    id: sidepanelSeparator

                    vertical: true

                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                }

                Loader {
                    id: previewLoader

                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.left: sidepanelSeparator.right
                    anchors.right: parent.right
                    active: sidepanel.visible
                    sourceComponent: root.provider?.sidepanel
                }
            }
        }

        EmptyState {
            title: "No results"
            description: {
                if (root.provider?.emptyMessage)
                    return root.provider.emptyMessage;
                return "No matches for “" + root.term + "”";
            }
            anchors.fill: parent
            visible: root.emptyVisible
        }
    }
}
