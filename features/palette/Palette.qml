pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.ui
import qs.config

Surface {
    id: root

    property alias text: inputRow.text
    property alias input: inputRow.input
    property var sources: []
    property var views: []
    // True while the palette is open and root Sources have entered; gates
    // dynamic role activation so typing cannot fire entered outside an open palette.
    property bool active: false
    padding: 0
    spacing: 0

    readonly property var activeView: root.views.length ? root.views[root.views.length - 1] : null
    readonly property var declaredSources: Array.from(root.sources ?? [])
    readonly property var exclusiveSources: root.declaredSources.filter(source => source?.sourceRole === SourceRole.exclusive)
    readonly property var exclusiveSource: root.exclusiveSources.length ? root.exclusiveSources[0] : null
    readonly property var primarySources: root.declaredSources.filter(source => source?.sourceRole === SourceRole.primary)
    readonly property var primarySource: root.primarySources.length ? root.primarySources[0] : null
    readonly property var fallbackSources: root.declaredSources.filter(source => source?.sourceRole === SourceRole.fallback)
    readonly property bool rootVisible: !root.activeView && !root.exclusiveSource
    readonly property var metadataSource: {
        if (root.activeView)
            return root.activeView;
        if (root.exclusiveSource)
            return root.exclusiveSource;
        return root.primarySource;
    }
    readonly property string placeholder: root.metadataSource ? root.metadataSource.placeholder : ""
    readonly property string emptyMessage: root.metadataSource ? root.metadataSource.emptyMessage : ""
    readonly property var inputIcon: root.metadataSource ? root.metadataSource.icon : Icons.search
    readonly property bool primaryLoading: root.primarySources.some(source => source?.loading ?? false)
    readonly property var primaryItems: root.rootVisible ? root.mergeSources(root.primarySources) : []
    // Winning precedence for the current query: "view" or a Source role.
    readonly property string stage: {
        if (root.activeView)
            return "view";
        if (root.exclusiveSource)
            return SourceRole.exclusive;
        if (root.primaryLoading || root.primaryItems.length > 0)
            return SourceRole.primary;
        return SourceRole.fallback;
    }
    readonly property var fallbackItems: root.stage === SourceRole.fallback ? root.mergeSources(root.fallbackSources) : []
    readonly property var items: {
        if (root.stage === "view")
            return root.activeView.items;
        if (root.stage === SourceRole.exclusive)
            return root.ownedItems(root.exclusiveSource);
        if (root.stage === SourceRole.primary)
            return root.primaryItems;
        return root.fallbackItems;
    }
    readonly property bool hasItems: root.items.length > 0
    readonly property bool loading: {
        if (root.stage === "view")
            return root.activeView.loading;
        if (root.stage === SourceRole.exclusive)
            return root.exclusiveSource.loading ?? false;
        if (root.stage === SourceRole.primary)
            return root.primaryLoading;
        return root.fallbackSources.some(source => source?.loading ?? false);
    }
    readonly property bool emptyVisible: !root.loading && !root.hasItems && root.emptyMessage !== ""
    readonly property bool showSidepanel: !!root.metadataSource?.sidepanel && root.hasItems
    readonly property int sidepanelWidth: {
        if (!root.showSidepanel)
            return 0;
        const ratio = Math.max(0, Math.min(1, root.metadataSource.sidepanelWidth));
        return Math.round(contentArea.width * ratio);
    }
    readonly property int listWidth: Math.max(0, contentArea.width - root.sidepanelWidth)
    readonly property var currentItem: listArea.currentItem
    readonly property var forwardingModel: root.activeView ? [root.activeView].concat(root.declaredSources) : root.declaredSources

    implicitWidth: PaletteStyle.width

    signal dismissed

    // Merge Sources by Relevance, then declaration order. Ties keep the
    // declared Source order and each Source's own Item order, so an empty query
    // lists apps before commands. Item copies carry their owning Source so
    // activation needs no Source scan.
    function mergeSources(sources) {
        const merged = [];
        for (let i = 0; i < sources.length; i++) {
            const source = sources[i];
            const items = source?.items ?? [];
            for (let j = 0; j < items.length; j++) {
                merged.push({
                    item: items[j],
                    relevance: items[j]?.relevance ?? 0,
                    source: source,
                    sourceOrder: i,
                    order: j
                });
            }
        }
        merged.sort((a, b) => {
            if (a.relevance !== b.relevance)
                return a.relevance > b.relevance ? -1 : 1;
            return a.sourceOrder - b.sourceOrder || a.order - b.order;
        });
        return merged.map(matched => root.ownItem(matched.item, matched.source));
    }

    // Exclusive Source Items keep their order while carrying their owning Source.
    function ownedItems(source) {
        const items = source?.items ?? [];
        const owned = [];
        for (let i = 0; i < items.length; i++)
            owned.push(root.ownItem(items[i], source));
        return owned;
    }

    // Items are plain data; keep the owner reference out of JSON and
    // enumeration while letting activation resolve it in one step.
    function ownItem(item, source) {
        const copy = Object.assign({}, item);
        Object.defineProperty(copy, "source", {
            value: source,
            enumerable: false
        });
        return copy;
    }

    // True while the palette consults `source` for the current query. Root
    // Sources see the query only at the palette root; a View sees it when
    // active; fallback Sources only when primary Sources yield no Items.
    function sourceConsulted(source) {
        if (!root.active)
            return false;
        if (root.stage === "view")
            return source === root.activeView;
        if (root.stage === SourceRole.exclusive)
            return source === root.exclusiveSource;
        if (root.stage === SourceRole.primary)
            return source?.sourceRole === SourceRole.primary;
        return source?.sourceRole === SourceRole.primary || source?.sourceRole === SourceRole.fallback;
    }

    function forwardedQuery(source) {
        return root.activeView && source !== root.activeView ? "" : root.text;
    }

    function forwardedItem(source) {
        return root.activeView && source !== root.activeView ? null : root.currentItem;
    }

    function accept(item) {
        if (!item)
            return;
        const source = root.activeView ?? item.source;
        if (!source)
            return;
        const next = source.activate(item);
        if (next)
            root.pushView(next);
        else
            root.dismissed();
    }

    // Root Sources enter once when the palette opens, not on every keystroke
    // or repeated open while already active.
    function open(argument = "") {
        root.text = argument;
        if (root.active)
            return;
        root.active = true;
        for (const source of root.sources)
            source?.entered();
    }

    // All view stack changes tear down removed Views and clear the shared
    // input through this one path.
    function setViews(next) {
        const removed = root.views.filter(view => !next.includes(view));
        root.text = "";
        listArea.resetPosition();
        root.views = next;
        for (const view of removed)
            view?.destroy();
    }

    function pushView(component) {
        const view = component.createObject(root);
        if (!view)
            return;
        root.setViews(root.views.concat([view]));
        view.entered();
    }

    function popView() {
        if (root.views.length === 0)
            return;
        root.setViews(root.views.slice(0, -1));
    }

    function close() {
        root.active = false;
        root.setViews([]);
    }

    function handleAction(name) {
        if (name === KeyMap.actions.accept) {
            root.accept(root.currentItem);
            return;
        }
        if (name === KeyMap.actions.copy) {
            if (root.input.selectedText)
                root.input.copy();
            else
                previewLoader.item?.copySelection?.();
            return;
        }
        if (name === KeyMap.actions.next) {
            listArea.next();
            return;
        }
        if (name === KeyMap.actions.prev) {
            listArea.previous();
            return;
        }
        if (name === KeyMap.actions.dismiss) {
            if (root.activeView)
                root.popView();
            else
                root.dismissed();
            return;
        }
        if (name === KeyMap.actions.popView)
            root.popView();
    }

    onTextChanged: listArea.resetPosition()

    Instantiator {
        model: root.forwardingModel

        delegate: Scope {
            id: forwarding

            required property var modelData

            Binding {
                target: forwarding.modelData
                property: "query"
                value: root.forwardedQuery(forwarding.modelData)
            }

            Binding {
                target: forwarding.modelData
                property: "currentItem"
                value: root.forwardedItem(forwarding.modelData)
            }

            Binding {
                target: forwarding.modelData
                property: "consulted"
                value: root.sourceConsulted(forwarding.modelData)
            }
        }
    }

    Instantiator {
        model: root.declaredSources

        delegate: Connections {
            id: lifecycle

            required property var modelData
            property string previousRole: SourceRole.none
            property bool ready: false

            target: modelData

            Component.onCompleted: {
                lifecycle.previousRole = modelData?.sourceRole ?? SourceRole.none;
                lifecycle.ready = true;
            }

            function onSourceRoleChanged() {
                if (!lifecycle.ready)
                    return;
                const next = modelData?.sourceRole ?? SourceRole.none;
                if (root.active && lifecycle.previousRole === SourceRole.none && next !== SourceRole.none)
                    modelData.entered();
                lifecycle.previousRole = next;
            }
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
            visible: root.loading
            width: PaletteStyle.indicatorWidth
            height: separator.thickness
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
                visible: !root.emptyVisible && root.listWidth > 0
                width: root.listWidth
                height: contentArea.height

                onAccepted: index => root.accept(root.items[index])
            }

            Item {
                id: sidepanel

                visible: root.showSidepanel && root.sidepanelWidth > 0
                width: root.sidepanelWidth
                height: contentArea.height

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
                    sourceComponent: root.metadataSource?.sidepanel
                }
            }
        }

        EmptyState {
            title: "No results"
            description: root.emptyMessage
            visible: root.emptyVisible
            anchors.fill: parent
        }
    }
}
