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
    readonly property var sourcesByRole: {
        const groups = {};
        groups[SourceRole.exclusive] = [];
        groups[SourceRole.primary] = [];
        groups[SourceRole.fallback] = [];
        for (const source of root.declaredSources) {
            const role = root.roleOf(source);
            const group = groups[role];
            if (group)
                group.push(source);
        }
        return groups;
    }
    readonly property var exclusiveSource: root.sourcesByRole[SourceRole.exclusive][0] ?? null
    readonly property var primarySources: root.sourcesByRole[SourceRole.primary]
    readonly property var primarySource: root.primarySources[0] ?? null
    readonly property var fallbackSources: root.sourcesByRole[SourceRole.fallback]
    // Resolves the winning Source state once: active View, exclusive Source,
    // primary merge, or fallback merge.
    readonly property var precedence: {
        if (root.activeView) {
            const view = root.activeView;
            return {
                source: view,
                items: () => view.items,
                loading: () => view.loading ?? false,
                consults: source => source === view
            };
        }
        if (root.exclusiveSource) {
            const exclusive = root.exclusiveSource;
            return {
                source: exclusive,
                items: () => root.ownedItems(exclusive),
                loading: () => exclusive.loading ?? false,
                consults: source => source === exclusive
            };
        }
        const primaryLoading = root.primarySources.some(source => source?.loading ?? false);
        const primaryItems = root.mergeSources(root.primarySources);
        if (primaryLoading || primaryItems.length > 0) {
            return {
                source: root.primarySource,
                items: () => primaryItems,
                loading: () => primaryLoading,
                consults: source => root.roleOf(source) === SourceRole.primary
            };
        }
        return {
            source: root.primarySource,
            items: () => root.mergeSources(root.fallbackSources),
            loading: () => root.fallbackSources.some(source => source?.loading ?? false),
            consults: source => root.roleOf(source) === SourceRole.primary || root.roleOf(source) === SourceRole.fallback
        };
    }
    readonly property var metadataSource: root.precedence.source
    readonly property string placeholder: root.metadataSource ? root.metadataSource.placeholder : ""
    readonly property string emptyMessage: root.metadataSource ? root.metadataSource.emptyMessage : ""
    readonly property var inputIcon: root.metadataSource ? root.metadataSource.icon : Icons.search
    readonly property var items: root.precedence.items()
    readonly property bool hasItems: root.items.length > 0
    readonly property bool loading: root.precedence.loading()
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
        merged.sort((a, b) => Matcher.compareRelevance(a, b) || a.sourceOrder - b.sourceOrder || a.order - b.order);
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

    function roleOf(source) {
        return source?.sourceRoleFor(root.text) ?? SourceRole.none;
    }

    // Root primary Sources are always consulted so their Items can resolve
    // precedence; other Sources consult the resolved precedence.
    function sourceConsulted(source) {
        if (!root.active)
            return false;
        if (!root.activeView && root.roleOf(source) === SourceRole.primary)
            return true;
        return root.precedence.consults(source);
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

            readonly property bool consulted: root.sourceConsulted(forwarding.modelData)

            function forwarded(value, empty) {
                return forwarding.consulted ? value : empty;
            }

            Binding {
                target: forwarding.modelData
                property: "query"
                value: forwarding.forwarded(root.text, "")
            }

            Binding {
                target: forwarding.modelData
                property: "currentItem"
                value: forwarding.forwarded(root.currentItem, null)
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
                if (root.active && lifecycle.previousRole === SourceRole.none && next !== SourceRole.none && next !== SourceRole.fallback)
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
