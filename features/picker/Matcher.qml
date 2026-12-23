pragma Singleton

import Quickshell

// Case- and diacritic-insensitive subsequence matcher for picker results.
Singleton {
    id: root

    // ASCII characters treated as word boundaries: whitespace and - _ . / \ :
    readonly property var boundary: {
        const table = [];
        for (let i = 0; i < 128; i++)
            table.push(0);
        for (const c of " \t\n\r\f\v-_./\\:")
            table[c.charCodeAt(0)] = 1;
        return table;
    }

    // Folds case and strips diacritics. Providers must normalize their item
    // `key` once so matching never re-normalizes entries per keystroke.
    function normalize(text) {
        const lowered = String(text ?? "").toLowerCase();
        if (typeof lowered.normalize !== "function")
            return lowered;

        return lowered.normalize("NFD").replace(/[\u0300-\u036f]/g, "");
    }

    // Returns -1 when `token` (prepared char codes) is not a subsequence of
    // `text`, otherwise a relevance score. Char codes avoid allocating a
    // substring per character on Qt's JS engine.
    function scoreToken(token, text) {
        const WEIGHT_MATCH = 1;
        const WEIGHT_CONSECUTIVE = 6;
        const WEIGHT_START = 8;
        const WEIGHT_BOUNDARY = 5;
        const MAX_GAP_PENALTY = 10;
        const GAP_PENALTY = 0.5;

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

            score += WEIGHT_MATCH;
            if (i === last + 1)
                score += WEIGHT_CONSECUTIVE;
            if (i === 0) {
                score += WEIGHT_START;
            } else {
                const previous = text.charCodeAt(i - 1);
                if (previous < 128 && root.boundary[previous] === 1)
                    score += WEIGHT_BOUNDARY;
            }

            last = i;
            matched++;
        }

        if (matched < length)
            return -1;

        const gap = last - first + 1 - length;
        return score - Math.min(MAX_GAP_PENALTY, Math.floor(gap * GAP_PENALTY));
    }

    // Filters `items` by `term` and returns up to `limit` results ranked by
    // relevance. Every whitespace-separated token must match as a subsequence;
    // consecutive runs and word starts rank higher, gaps are penalized, and
    // ties keep source order. Items must carry a normalized `key`.
    function filter(items, term, limit) {
        const query = normalize(term).trim();
        const max = limit ?? items.length;
        if (!query)
            return items.slice(0, max);

        const tokens = [];
        for (const part of query.split(/\s+/)) {
            const codes = [];
            for (let i = 0; i < part.length; i++)
                codes.push(part.charCodeAt(i));
            tokens.push(codes);
        }

        // Parallel arrays avoid one object allocation per match, which
        // dominates filter cost on large result sets.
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

        // Sort positions, not items, so ties can fall back to source order.
        const order = [];
        for (let k = 0; k < indices.length; k++)
            order.push(k);
        order.sort((a, b) => scores[b] - scores[a] || indices[a] - indices[b]);

        const results = [];
        const count = Math.min(max, order.length);
        for (let k = 0; k < count; k++)
            results.push(items[indices[order[k]]]);
        return results;
    }
}
