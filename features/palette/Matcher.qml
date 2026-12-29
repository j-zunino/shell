pragma Singleton

import Quickshell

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

    // Views must normalize item keys once so matching never re-normalizes
    // entries per keystroke.
    function normalize(text) {
        const lowered = String(text ?? "").toLowerCase();
        if (!/[^\x00-\x7f]/.test(lowered))
            return lowered;
        if (typeof lowered.normalize !== "function")
            return lowered;

        return lowered.normalize("NFD").replace(/[\u0300-\u036f]/g, "");
    }

    // Returns -1 when `token` (split into characters) is not a subsequence of
    // `text`, otherwise a relevance score. Native indexOf skips non-matching
    // characters faster than scanning them in JS.
    function scoreToken(token, text, boundary) {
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

        while (matched < length) {
            const i = text.indexOf(token[matched], last + 1);
            if (i < 0)
                return -1;

            if (first < 0)
                first = i;

            score += WEIGHT_MATCH;
            if (i === last + 1)
                score += WEIGHT_CONSECUTIVE;
            if (i === 0) {
                score += WEIGHT_START;
            } else {
                const previous = text.charCodeAt(i - 1);
                if (previous < 128 && boundary[previous] === 1)
                    score += WEIGHT_BOUNDARY;
            }

            last = i;
            matched++;
        }

        const gap = last - first + 1 - length;
        return score - Math.min(MAX_GAP_PENALTY, Math.floor(gap * GAP_PENALTY));
    }

    function tokenize(query) {
        return query.split(/\s+/).map(part => part.split(""));
    }

    // Returns -1 when any token is not a subsequence of `key`, otherwise the
    // summed token score.
    function scoreKey(key, tokens, boundary) {
        let total = 0;
        for (let t = 0; t < tokens.length; t++) {
            const score = root.scoreToken(tokens[t], key, boundary);
            if (score < 0)
                return -1;
            total += score;
        }
        return total;
    }

    function score(key, term) {
        const query = root.normalize(term).trim();
        if (!query)
            return 0;
        return root.scoreKey(key, root.tokenize(query), root.boundary);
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

        const tokens = root.tokenize(query);
        const boundary = root.boundary;

        // Parallel arrays avoid one object allocation per match, which
        // dominates filter cost on large result sets.
        const indices = [];
        const scores = [];
        for (let i = 0; i < items.length; i++) {
            const total = root.scoreKey(items[i].key, tokens, boundary);
            if (total >= 0) {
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
