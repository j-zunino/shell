pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.ui
import qs.config

Surface {
    id: root

    property alias text: inputRow.text
    property alias input: inputRow.input
    property var modes: []

    // Pending confirmation is identified by item and action; it resets when the
    // query, selection, mode or visibility changes.
    property string pending: ""

    padding: 0
    spacing: 0
    implicitWidth: PickerStyle.width

    readonly property var mode: root.selectMode(root.text)
    readonly property var parsed: root.parse(root.text, root.mode)
    readonly property string query: root.parsed.text
    readonly property var sources: root.mode?.sources ?? []
    readonly property var results: root.computeResults()
    readonly property bool hasItems: root.results.length > 0
    readonly property bool loading: root.sources.some(source => !!source?.loading)
    readonly property string emptyMessage: root.selectEmptyMessage()
    readonly property bool emptyVisible: {
        if (root.loading || root.hasItems)
            return false;
        return root.query !== "" || root.emptyMessage !== "";
    }
    readonly property var preview: root.currentItem?.preview ?? null
    readonly property bool showSidepanel: !!root.preview && root.hasItems
    readonly property int sidepanelWidth: {
        if (!root.showSidepanel)
            return 0;
        const ratio = Math.max(0, Math.min(1, PickerStyle.sidepanelWidth));
        return Math.round(contentArea.width * ratio);
    }
    readonly property int listWidth: Math.max(0, contentArea.width - root.sidepanelWidth)
    readonly property var currentItem: listArea.currentItem
    readonly property var context: ({
            close: () => root.dismissed(),
            open: (modeId, text) => root.open(modeId, text),
            notify: message => root.notify(message)
        })

    signal dismissed

    // Parses input once into raw input, matched mode prefix, text after the
    // prefix, and the first word / remainder of that text.
    function parse(text, mode) {
        const raw = String(text ?? "");
        const prefix = String(mode?.prefix ?? "");
        const body = raw.slice(prefix.length).trim();
        const space = body.search(/\s/);
        return {
            raw: raw,
            prefix: prefix,
            text: body,
            head: space < 0 ? body : body.slice(0, space),
            rest: space < 0 ? "" : body.slice(space).trim()
        };
    }

    // Longest matching prefix wins so modes can share initial characters.
    function selectMode(text) {
        const raw = String(text ?? "");
        let best = null;
        for (const candidate of root.modes ?? []) {
            if (!candidate)
                continue;
            const prefix = String(candidate.prefix ?? "");
            if (!prefix || !raw.startsWith(prefix))
                continue;
            if (!best || prefix.length > String(best.prefix ?? "").length)
                best = candidate;
        }
        if (best)
            return best;
        return (root.modes ?? []).find(candidate => candidate && String(candidate.prefix ?? "") === "") ?? null;
    }

    function selectEmptyMessage() {
        if (root.mode?.emptyMessage)
            return root.mode.emptyMessage;
        for (const source of root.sources) {
            if (source?.emptyMessage)
                return source.emptyMessage;
        }
        return "";
    }

    function computeResults() {
        const parsed = root.parsed;
        const query = parsed.text;
        const merged = [];
        const list = root.sources ?? [];

        for (let s = 0; s < list.length; s++) {
            const source = list[s];
            if (!source)
                continue;

            const ranked = Matcher.rank(source.prepared ?? [], query, source.limit);
            for (let k = 0; k < ranked.items.length; k++) {
                merged.push({
                    item: ranked.items[k],
                    score: ranked.scores[k],
                    source: s,
                    index: ranked.indices[k],
                    matched: false
                });
            }

            if (source.match) {
                const dynamic = source.match(parsed) ?? [];
                const count = source.limit > 0 ? Math.min(source.limit, dynamic.length) : dynamic.length;
                for (let i = 0; i < count; i++)
                    merged.push({
                        item: dynamic[i],
                        score: -1,
                        source: s,
                        index: i,
                        matched: true
                    });
            }
        }

        // Items built by a source's match() are tailored to the typed input, so
        // they rank ahead of static matches; ties keep score and source order.
        merged.sort((a, b) => {
            if (a.matched !== b.matched)
                return a.matched ? -1 : 1;
            return b.score - a.score || a.source - b.source || a.index - b.index;
        });

        const seen = new Set();
        const results = [];
        for (const entry of merged) {
            const id = entry.item?.id;
            if (id !== undefined && id !== null && id !== "") {
                if (seen.has(id))
                    continue;
                seen.add(id);
            }
            results.push(entry.item);
        }
        return results;
    }

    function updateQueries() {
        for (const source of root.sources) {
            if (source)
                source.query = root.query;
        }
    }

    function activateSources() {
        root.updateQueries();
        for (const source of root.sources) {
            if (source)
                source.activate();
        }
    }

    function updateCurrentItem() {
        const active = root.sources;
        for (const mode of root.modes ?? []) {
            for (const source of mode?.sources ?? []) {
                if (source)
                    source.currentItem = active.includes(source) ? root.currentItem : null;
            }
        }
    }

    function clearPending() {
        root.pending = "";
    }

    function accept(item) {
        if (!item)
            return;
        const action = item.actions?.[0];
        if (!action || typeof action.run !== "function")
            return;
        const token = String(item.id ?? "") + "\u0000" + String(action.id ?? "");
        if (action.confirm && root.pending !== token) {
            root.pending = token;
            return;
        }
        root.pending = "";
        action.run(root.context);
    }

    function open(modeId, text = "") {
        const mode = (root.modes ?? []).find(candidate => candidate && candidate.id === modeId);
        if (!mode)
            return;
        root.text = String(mode.prefix ?? "") + String(text ?? "");
        root.clearPending();
        listArea.resetPosition();
    }

    function notify(message) {
        Quickshell.execDetached(["notify-send", "Shell", String(message ?? "")]);
    }

    function reset() {
        root.text = "";
        root.pending = "";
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
        if (name === "prev")
            listArea.previous();
    }

    onTextChanged: listArea.resetPosition()
    onParsedChanged: root.clearPending()
    onQueryChanged: root.updateQueries()
    onModeChanged: Qt.callLater(root.activateSources)
    onSourcesChanged: {
        root.updateQueries();
        root.updateCurrentItem();
    }
    onCurrentItemChanged: {
        root.clearPending();
        root.updateCurrentItem();
    }
    Component.onCompleted: root.activateSources()

    PickerInput {
        id: inputRow

        placeholder: root.mode?.placeholder ?? ""
        icon: root.mode?.icon ?? Icons.search
        width: parent.width

        onAction: name => root.handleAction(name)
    }

    Separator {
        id: separator

        width: parent.width

        Rectangle {
            id: indicator

            color: Theme.muted
            width: PickerStyle.indicatorWidth
            height: separator.thickness
            visible: root.loading
            anchors.verticalCenter: parent.verticalCenter

            XAnimator on x {
                from: -indicator.width
                to: separator.width
                duration: PickerStyle.indicatorDuration
                loops: Animation.Infinite
                running: root.loading
            }
        }
    }

    Item {
        id: contentArea

        width: parent.width
        height: PickerStyle.listHeight + PickerStyle.listPadding * 2

        Row {
            anchors.fill: parent
            spacing: 0

            PickerList {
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
                    sourceComponent: root.preview
                }
            }
        }

        EmptyState {
            title: "No results"
            description: {
                if (root.emptyMessage)
                    return root.emptyMessage;
                return "No matches for “" + root.query + "”";
            }
            anchors.fill: parent
            visible: root.emptyVisible
        }
    }
}
