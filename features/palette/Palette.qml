pragma ComponentBehavior: Bound

import QtQuick
import qs.ui
import qs.config

Surface {
    id: root

    property alias text: inputRow.text
    property alias input: inputRow.input
    property var sources: []
    property var commands: []
    property var views: []
    property CalcFallback calc: CalcFallback {}

    padding: 0
    spacing: 0
    implicitWidth: PaletteStyle.width

    readonly property string term: root.text.trim()
    readonly property string placeholder: {
        if (root.activeView)
            return root.activeView.placeholder;
        if (root.calcActive)
            return "Calculate…";
        return root.primarySource ? root.primarySource.placeholder : "";
    }
    readonly property string emptyMessage: {
        if (root.activeView)
            return root.activeView.emptyMessage;
        if (root.calcActive)
            return root.calc.emptyMessage;
        return root.primarySource ? root.primarySource.emptyMessage : "";
    }
    readonly property string calcExpression: {
        if (root.activeView)
            return "";
        if (root.calcActive)
            return root.text.slice(1).trim();
        if (root.fallbackEligible)
            return root.term;
        return "";
    }
    readonly property var inputIcon: {
        if (root.activeView)
            return root.activeView.icon;
        if (root.calcActive)
            return Icons.calc;
        return root.primarySource ? root.primarySource.icon : [];
    }
    readonly property var primarySource: root.sources.length ? root.sources[0] : null
    readonly property bool primaryLoading: root.primarySource ? root.primarySource.loading : false
    readonly property var activeView: root.views.length ? root.views[root.views.length - 1] : null
    readonly property bool calcActive: !root.activeView && root.text.startsWith("=")
    readonly property bool fallbackEligible: !root.activeView && !root.calcActive && !root.primaryLoading && root.term.length >= 3 && root.rootItems.length === 0
    readonly property bool calcShown: root.calcActive || root.fallbackEligible
    readonly property var commandIndex: Array.from(root.commands).map((command, index) => ({
            command: command,
            titleKey: Matcher.normalize(command.title ?? ""),
            aliasKey: Matcher.normalize(command.alias ?? ""),
            keywordKeys: Array.from(command.keywords ?? []).map(keyword => Matcher.normalize(keyword)),
            item: {
                id: "command:" + index,
                title: command.title ?? "",
                key: Matcher.normalize(command.title ?? ""),
                icon: typeof command.icon === "string" ? command.icon : "",
                glyph: Array.isArray(command.icon) ? command.icon : [],
                command: command
            }
        }))
    readonly property var rootItems: {
        if (root.activeView || root.calcActive)
            return [];
        return root.matchRoot(root.term);
    }
    readonly property var items: {
        if (root.activeView)
            return root.activeView.items;
        if (root.calcShown)
            return root.calc.item ? [root.calc.item] : [];
        return root.rootItems;
    }
    readonly property bool hasItems: root.items.length > 0
    readonly property bool loading: {
        if (root.activeView)
            return root.activeView.loading;
        if (root.calcShown)
            return root.calc.loading;
        return root.primaryLoading;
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

    // Apps first then commands on an empty query; commands rank by alias,
    // title, then keyword and share source-order tie-breaking with apps.
    function matchRoot(term) {
        const apps = root.primarySource ? root.primarySource.items : [];
        const commands = root.commandIndex;
        const query = Matcher.normalize(term).trim();

        if (!query) {
            const items = apps.slice();
            for (const candidate of commands)
                items.push(candidate.item);
            return items;
        }

        const tokens = Matcher.tokenize(query);
        const boundary = Matcher.boundary;
        const matches = [];
        for (let i = 0; i < apps.length; i++) {
            matches.push({
                item: apps[i],
                tier: 2,
                score: apps[i].relevance ?? 0,
                order: i
            });
        }
        for (let i = 0; i < commands.length; i++) {
            const rank = root.rankCommand(commands[i], query, tokens, boundary);
            if (!rank)
                continue;
            matches.push({
                item: commands[i].item,
                tier: rank.tier,
                score: rank.score,
                order: apps.length + i
            });
        }
        matches.sort((a, b) => a.tier - b.tier || b.score - a.score || a.order - b.order);
        return matches.map(match => match.item);
    }

    function rankCommand(candidate, query, tokens, boundary) {
        if (candidate.aliasKey) {
            if (candidate.aliasKey === query)
                return { tier: 0, score: 0 };
            if (candidate.aliasKey.startsWith(query))
                return { tier: 1, score: 0 };
        }
        const titleScore = Matcher.scoreTokens(candidate.titleKey, tokens, boundary);
        if (titleScore >= 0)
            return { tier: 2, score: titleScore };

        let keywordScore = -1;
        for (const key of candidate.keywordKeys) {
            const score = Matcher.scoreTokens(key, tokens, boundary);
            if (score > keywordScore)
                keywordScore = score;
        }
        if (keywordScore >= 0)
            return { tier: 3, score: keywordScore };
        return null;
    }

    function accept(item) {
        if (!item)
            return;
        if (root.activeView) {
            const view = root.activeView;
            const next = view.activate(item);
            if (next)
                root.pushView(next);
            else
                root.dismissed();
            return;
        }
        if (item.command) {
            const command = item.command;
            if (command.view) {
                root.pushView(command.view);
                return;
            }
            command.run();
            root.dismissed();
            return;
        }
        if (root.calcShown) {
            root.calc.activate(item);
            root.dismissed();
            return;
        }
        const source = root.primarySource;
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
        target: root.calc
        property: "expression"
        value: root.calcExpression
    }

    Binding {
        target: root.calc
        property: "allowIdentity"
        value: root.calcActive
    }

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
