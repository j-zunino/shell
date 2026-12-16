pragma Singleton

import Quickshell

// TODO: AI Generated, will rewrite if its slop or replaced with dependency

Singleton {
    id: root

    // Characters treated as word boundaries: \s - _ . / \ :
    readonly property var boundary: {
        const table = [];
        for (let i = 0; i < 128; i++)
            table.push(0);
        for (const c of " \t\n\r\f\v-_./\\:")
            table[c.charCodeAt(0)] = 1;
        return table;
    }

    // Items carry a `key` already run through normalize(); returns a ranked,
    // capped list. Every whitespace-separated token must be a subsequence,
    // consecutive matches and word starts rank high, gaps are penalised, ties
    // keep source order.
    // Folds case and diacritics. Providers must run their `key` through this
    // once, so matching never re-normalizes the same strings per keystroke.
    function normalize(text) {
        const lowered = (text ?? "").toLowerCase();
        if (typeof lowered.normalize !== "function")
            return lowered;

        // V4 supports normalize(); the combining-mark range avoids \p{M} escapes.
        return lowered.normalize("NFD").replace(/[\u0300-\u036f]/g, "");
    }

    // -1 when `token` is not a subsequence of `text`, otherwise a relevance score.
    // `token` is an array of char codes, prepared once per filter() call. Char
    // codes avoid allocating a substring per character on Qt's JS engine.
    function scoreToken(token, text) {
        const length = token.length;
        let matched = 0;
        let score = 0;
        let last = -2;
        let first = -1;

        for (let i = 0; i < text.length && matched < length; i++) {
            if (text.charCodeAt(i) !== token[matched])
                continue;

            if (first < 0)
                first = i;

            score += 1;
            if (i === last + 1)
                score += 6;
            if (i === 0)
                score += 8;
            else if (text.charCodeAt(i - 1) < 128 && root.boundary[text.charCodeAt(i - 1)] === 1)
                score += 5;

            last = i;
            matched++;
        }

        if (matched < length)
            return -1;

        return score - Math.min(10, Math.floor((last - first + 1 - length) * 0.5));
    }

    function filter(items, term, limit) {
        const query = normalize(term).trim();
        if (!query)
            return items.slice(0, limit);

        // Convert each token once instead of indexing the token string per char.
        const parts = query.split(/\s+/);
        const tokens = [];
        for (let t = 0; t < parts.length; t++) {
            const codes = [];
            for (let i = 0; i < parts[t].length; i++)
                codes.push(parts[t].charCodeAt(i));
            tokens.push(codes);
        }

        // Matches are tracked as parallel arrays; allocating one object per match
        // dominates filter cost on large lists.
        const indices = [];
        const scores = [];
        for (let i = 0; i < items.length; i++) {
            const key = items[i].key;
            let total = 0;
            let matched = true;
            for (let t = 0; t < tokens.length; t++) {
                const score = root.scoreToken(tokens[t], key);
                if (score < 0) {
                    matched = false;
                    break;
                }
                total += score;
            }
            if (matched) {
                indices.push(i);
                scores.push(total);
            }
        }

        // Sort positions (not items) so ties can fall back to source order.
        const order = [];
        for (let k = 0; k < indices.length; k++)
            order.push(k);
        order.sort((a, b) => scores[b] - scores[a] || indices[a] - indices[b]);

        const results = [];
        const count = Math.min(limit, order.length);
        for (let k = 0; k < count; k++)
            results.push(items[indices[order[k]]]);
        return results;
    }
}
