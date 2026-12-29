import QtQuick

// Root primary Source for declared Commands. Command declarations stay in the
// shell; this Source turns them into Items, owns alias/title/keyword matching
// and Relevance scoring, and activates a Command by running it or returning
// the View Source to push.
Source {
    id: root

    property var commands: []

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
    items: root.match(root.query)

    function match(rawQuery) {
        const query = Matcher.normalize(rawQuery).trim();
        const candidates = root.candidates;
        if (!query)
            return candidates.map(candidate => Object.assign({}, candidate.item, { relevance: 0 }));

        const tokens = Matcher.tokenize(query);
        const boundary = Matcher.boundary;
        const matches = [];
        for (let i = 0; i < candidates.length; i++) {
            const relevance = root.relevance(candidates[i], query, tokens, boundary);
            if (relevance === null)
                continue;
            matches.push({
                candidate: candidates[i],
                relevance: relevance,
                order: i
            });
        }
        matches.sort((a, b) => {
            if (a.relevance !== b.relevance)
                return a.relevance > b.relevance ? -1 : 1;
            return a.order - b.order;
        });
        return matches.map(match => Object.assign({}, match.candidate.item, { relevance: match.relevance }));
    }

    // Relevance bands preserve the previous command ranking: exact alias >
    // alias prefix > title/app matcher scores >= 0 > keyword scores, with
    // keyword scores mapped below zero while keeping their relative order.
    function relevance(candidate, query, tokens, boundary) {
        if (candidate.aliasKey) {
            if (candidate.aliasKey === query)
                return Infinity;
            if (candidate.aliasKey.startsWith(query))
                return Number.MAX_VALUE;
        }
        const titleScore = Matcher.scoreTokens(candidate.titleKey, tokens, boundary);
        if (titleScore >= 0)
            return titleScore;

        let keywordScore = -1;
        for (const key of candidate.keywordKeys) {
            const score = Matcher.scoreTokens(key, tokens, boundary);
            if (score > keywordScore)
                keywordScore = score;
        }
        if (keywordScore >= 0)
            return -1 / (keywordScore + 1);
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
