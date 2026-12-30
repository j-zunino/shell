import QtQuick

// Primary Source for declared Commands. Command declarations stay in the
// shell; this Source turns them into Items, owns alias/title/keyword matching
// and Relevance ranking, and activates a Command by running it or returning
// the View Source to push.
Source {
    id: root

    property var commands: []

    // Relevance bands preserve the established command ranking: exact alias >
    // alias prefix > title/app Matcher Relevance (>= 0) > keyword Relevance,
    // mapped below zero while keeping its relative order.
    readonly property real exactAliasRelevance: Number.POSITIVE_INFINITY
    readonly property real prefixAliasRelevance: Number.MAX_VALUE

    readonly property var candidates: Array.from(root.commands ?? []).map((command, index) => ({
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
    items: Matcher.rankBy(root.candidates, root.query, root.relevance, candidate => candidate.item)

    function keywordRelevance(relevance) {
        // Keyword matches rank below primary matches while preserving order.
        return -1 / (relevance + 1);
    }

    function relevance(candidate, query, tokens, boundary) {
        if (candidate.aliasKey) {
            if (candidate.aliasKey === query)
                return root.exactAliasRelevance;
            if (candidate.aliasKey.startsWith(query))
                return root.prefixAliasRelevance;
        }
        const titleRelevance = Matcher.tokensRelevance(candidate.titleKey, tokens, boundary);
        if (titleRelevance >= 0)
            return titleRelevance;

        let bestKeywordRelevance = -1;
        for (const key of candidate.keywordKeys) {
            const matchedRelevance = Matcher.tokensRelevance(key, tokens, boundary);
            if (matchedRelevance > bestKeywordRelevance)
                bestKeywordRelevance = matchedRelevance;
        }
        if (bestKeywordRelevance >= 0)
            return root.keywordRelevance(bestKeywordRelevance);
        return null;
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
