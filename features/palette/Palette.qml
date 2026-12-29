pragma ComponentBehavior: Bound

import QtQuick
import qs.ui
import qs.config

Surface {
    id: root

    property alias text: inputRow.text
    property alias input: inputRow.input
    property var sources: []
    property var views: []

    padding: 0
    spacing: 0
    implicitWidth: PaletteStyle.width

    readonly property string term: root.text.trim()
    readonly property var activeView: root.views.length ? root.views[root.views.length - 1] : null
    readonly property var declaredSources: Array.from(root.sources ?? [])
    readonly property var exclusiveSources: root.declaredSources.filter(source => source?.sourceRole === "exclusive")
    readonly property var exclusiveSource: root.exclusiveSources.length ? root.exclusiveSources[0] : null
    readonly property var primarySources: root.declaredSources.filter(source => source?.sourceRole === "primary")
    readonly property var primarySource: root.primarySources.length ? root.primarySources[0] : null
    readonly property var fallbackSources: root.declaredSources.filter(source => source?.sourceRole === "fallback")
    readonly property var metadataSource: {
        if (root.activeView)
            return root.activeView;
        if (root.exclusiveSource)
            return root.exclusiveSource;
        return root.primarySource;
    }
    readonly property string placeholder: root.metadataSource ? root.metadataSource.placeholder : ""
    readonly property string emptyMessage: root.metadataSource ? root.metadataSource.emptyMessage : ""
    readonly property var inputIcon: root.metadataSource ? root.metadataSource.icon : []
    readonly property bool primaryLoading: root.primarySources.some(source => source?.loading ?? false)
    readonly property var primaryItems: {
        if (root.activeView || root.exclusiveSource)
            return [];
        return root.mergeSources(root.primarySources);
    }
    readonly property var fallbackItems: {
        if (root.activeView || root.exclusiveSource || root.primaryLoading || root.primaryItems.length > 0)
            return [];
        return root.mergeSources(root.fallbackSources);
    }
    readonly property var items: {
        if (root.activeView)
            return root.activeView.items;
        if (root.exclusiveSource)
            return root.exclusiveSource.items ?? [];
        if (root.primaryLoading || root.primaryItems.length > 0)
            return root.primaryItems;
        return root.fallbackItems;
    }
    readonly property bool hasItems: root.items.length > 0
    readonly property bool loading: {
        if (root.activeView)
            return root.activeView.loading;
        if (root.exclusiveSource)
            return root.exclusiveSource.loading ?? false;
        if (root.primaryLoading)
            return true;
        if (root.primaryItems.length > 0)
            return false;
        return root.fallbackSources.some(source => source?.loading ?? false);
    }
    readonly property bool emptyVisible: {
        if (root.loading || root.hasItems)
            return false;
        if (root.activeView)
            return root.term !== "" || root.activeView.emptyMessage !== "";
        return root.term !== "";
    }
    readonly property bool showSidepanel: !!root.activeView?.sidepanel && root.hasItems
    readonly property int sidepanelWidth: {
        if (!root.showSidepanel)
            return 0;
        const ratio = Math.max(0, Math.min(1, root.activeView.sidepanelWidth));
        return Math.round(contentArea.width * ratio);
    }
    readonly property int listWidth: Math.max(0, contentArea.width - root.sidepanelWidth)
    readonly property var currentItem: listArea.currentItem

    signal dismissed

    // Merge Sources by Relevance, then declaration order. Ties keep the
    // declared Source order and each Source's own Item order, so an empty query
    // lists apps before commands.
    function mergeSources(sources) {
        const merged = [];
        for (let i = 0; i < sources.length; i++) {
            const items = sources[i]?.items ?? [];
            for (let j = 0; j < items.length; j++) {
                merged.push({
                    item: items[j],
                    relevance: items[j]?.relevance ?? 0,
                    source: i,
                    order: j
                });
            }
        }
        merged.sort((a, b) => {
            if (a.relevance !== b.relevance)
                return a.relevance > b.relevance ? -1 : 1;
            return a.source - b.source || a.order - b.order;
        });
        return merged.map(entry => entry.item);
    }

    // The Item's owning Source activates it; the palette only applies the
    // done-or-View outcome.
    function sourceFor(item) {
        for (const source of root.sources ?? []) {
            const items = source?.items ?? [];
            for (let i = 0; i < items.length; i++) {
                if (items[i] === item)
                    return source;
            }
        }
        return null;
    }

    function accept(item) {
        if (!item)
            return;
        const source = root.activeView ?? root.sourceFor(item);
        if (!source)
            return;
        const next = source.activate(item);
        if (next)
            root.pushView(next);
        else
            root.dismissed();
    }

    // Root Sources enter when the palette opens, not on every keystroke.
    function enter() {
        for (const source of root.sources)
            source?.entered();
    }

    function pushView(component) {
        const view = component.createObject(root);
        if (!view)
            return;
        root.text = "";
        listArea.resetPosition();
        root.views = root.views.concat([view]);
    }

    function popView() {
        if (root.views.length === 0)
            return;
        const view = root.views[root.views.length - 1];
        root.views = root.views.slice(0, -1);
        view?.destroy();
        root.text = "";
        listArea.resetPosition();
    }

    function reset() {
        const views = root.views;
        root.views = [];
        for (const view of views)
            view?.destroy();
        root.text = "";
        listArea.resetPosition();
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
        if (name === "prev") {
            listArea.previous();
            return;
        }
        if (name === "back") {
            if (root.activeView)
                root.popView();
            else
                root.dismissed();
            return;
        }
        if (name === "pop")
            root.popView();
    }

    onTextChanged: listArea.resetPosition()
    onActiveViewChanged: root.activeView?.entered()

    Binding {
        target: root.activeView
        property: "query"
        value: root.text
        when: root.activeView !== null
    }

    Binding {
        target: root.activeView
        property: "currentItem"
        value: root.currentItem
        when: root.activeView !== null
    }

    Instantiator {
        model: root.sources

        delegate: Binding {
            required property var modelData

            target: modelData
            property: "query"
            value: root.text
        }
    }

    Instantiator {
        model: root.sources

        delegate: Binding {
            required property var modelData

            target: modelData
            property: "currentItem"
            value: root.currentItem
        }
    }

    PaletteInput {
        id: inputRow

        placeholder: root.placeholder
        icon: root.inputIcon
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

                items: root.items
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
                    sourceComponent: root.activeView?.sidepanel
                }
            }
        }

        EmptyState {
            title: "No results"
            description: root.emptyMessage
            anchors.fill: parent
            visible: root.emptyVisible
        }
    }
}
