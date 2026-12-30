import QtQuick

// Primary Source for declared Commands. Command declarations stay in the
// shell; this Source turns them into Items, owns alias/title/keyword matching
// and Relevance ranking, and activates a Command by running it or returning
// the View Source to push.
Source {
    id: root

    property var commands: []
    items: {
        return Matcher.rankBy(root.candidates, root.query, root.relevance,
            candidate => candidate.item);
    }

    // Command ranking bands: exact alias ranks above finite Relevance; title
    // Matcher Relevance (>= 0) beats keyword matches, which are mapped below
    // zero while keeping their relative order.
    readonly property real exactAliasRelevance: Number.POSITIVE_INFINITY
    readonly property var candidates: {
        return Array.from(root.commands ?? []).map((command, index) =>
            root.candidate(command, index));
    }

    function candidate(command, index) {
        const item = ItemFactory.create({
            id: "command:" + index,
            title: command.title ?? "",
            icon: typeof command.icon === "string" ? command.icon : "",
            glyph: Array.isArray(command.icon) ? command.icon : [],
            command: command
        });
        return {
            titleKey: item.key,
            aliasKey: Matcher.normalize(command.alias ?? ""),
            keywordKeys: Array.from(command.keywords ?? []).map(keyword => Matcher.normalize(keyword)),
            item: item
        };
    }

    function keywordRelevance(relevance) {
        // Keyword matches rank below primary matches while preserving order.
        return -1 / (relevance + 1);
    }

    function aliasRelevance(candidate, query) {
        if (!candidate.aliasKey || candidate.aliasKey !== query)
            return null;
        return root.exactAliasRelevance;
    }

    function titleRelevance(candidate, query) {
        const relevance = Matcher.relevance(candidate.titleKey, query);
        return relevance >= 0 ? relevance : null;
    }

    function keywordMatchRelevance(candidate, query) {
        let bestRelevance = -1;
        for (const key of candidate.keywordKeys) {
            const relevance = Matcher.relevance(key, query);
            if (relevance > bestRelevance)
                bestRelevance = relevance;
        }
        return bestRelevance >= 0 ? root.keywordRelevance(bestRelevance) : null;
    }

    function relevance(candidate, query) {
        return root.aliasRelevance(candidate, query)
            ?? root.titleRelevance(candidate, query)
            ?? root.keywordMatchRelevance(candidate, query);
    }

    function activate(item) {
        const command = item?.command;
        if (!command)
            return null;
        if (command.view)
            return command.view;
        command.run();
        return null;
    }
}
