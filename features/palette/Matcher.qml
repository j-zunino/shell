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

    // Sources must normalize item keys once so matching never re-normalizes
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
    // `text`, otherwise its Relevance. Native indexOf skips non-matching
    // characters faster than scanning them in JS.
    function tokenRelevance(token, text, boundary) {
        const WEIGHT_MATCH = 1;
        const WEIGHT_CONSECUTIVE = 6;
        const WEIGHT_START = 8;
        const WEIGHT_BOUNDARY = 5;
        const MAX_GAP_PENALTY = 10;
        const GAP_PENALTY = 0.5;

        const length = token.length;
        let matched = 0;
        let relevance = 0;
        let last = -2;
        let first = -1;

        while (matched < length) {
            const i = text.indexOf(token[matched], last + 1);
            if (i < 0)
                return -1;

            if (first < 0)
                first = i;

            relevance += WEIGHT_MATCH;
            if (i === last + 1)
                relevance += WEIGHT_CONSECUTIVE;
            if (i === 0) {
                relevance += WEIGHT_START;
            } else {
                const previous = text.charCodeAt(i - 1);
                if (previous < 128 && boundary[previous] === 1)
                    relevance += WEIGHT_BOUNDARY;
            }

            last = i;
            matched++;
        }

        const gap = last - first + 1 - length;
        return relevance - Math.min(MAX_GAP_PENALTY, Math.floor(gap * GAP_PENALTY));
    }

    function tokenize(query) {
        return query.split(/\s+/).map(part => part.split(""));
    }

    // Returns -1 when any token is not a subsequence of `key`, otherwise the
    // summed token Relevance.
    function tokensRelevance(key, tokens, boundary) {
        let total = 0;
        for (let t = 0; t < tokens.length; t++) {
            const relevance = root.tokenRelevance(tokens[t], key, boundary);
            if (relevance < 0)
                return -1;
            total += relevance;
        }
        return total;
    }

    // Selects `items` by `term` and returns the matched item indices and
    // Relevance values in ranked order. Every whitespace-separated token must
    // match as a subsequence; consecutive runs and word starts rank higher,
    // gaps are penalized, and ties keep source order. Items must carry a
    // normalized `key`.
    function select(items, term, limit) {
        const query = normalize(term).trim();
        const max = limit ?? items.length;
        const selected = {
            indices: [],
            relevances: []
        };
        if (!query) {
            const count = Math.min(max, items.length);
            for (let i = 0; i < count; i++) {
                selected.indices.push(i);
                selected.relevances.push(0);
            }
            return selected;
        }

        const tokens = root.tokenize(query);
        const boundary = root.boundary;

        // Parallel arrays avoid one object allocation per match, which
        // dominates filter cost on large result sets.
        const indices = [];
        const relevances = [];
        for (let i = 0; i < items.length; i++) {
            const total = root.tokensRelevance(items[i].key, tokens, boundary);
            if (total >= 0) {
                indices.push(i);
                relevances.push(total);
            }
        }

        // Sort positions, not items, so ties can fall back to source order.
        const order = [];
        for (let k = 0; k < indices.length; k++)
            order.push(k);
        order.sort((a, b) => relevances[b] - relevances[a] || indices[a] - indices[b]);

        const count = Math.min(max, order.length);
        for (let k = 0; k < count; k++) {
            selected.indices.push(indices[order[k]]);
            selected.relevances.push(relevances[order[k]]);
        }
        return selected;
    }

    // Filters `items` by `term` and returns up to `limit` results ranked by
    // Relevance, preserving item identity. Ties keep source order.
    function filter(items, term, limit) {
        const selected = root.select(items, term, limit);
        const results = [];
        for (let k = 0; k < selected.indices.length; k++)
            results.push(items[selected.indices[k]]);
        return results;
    }

    // Filters `items` by `term` and returns up to `limit` Item copies ranked by
    // Relevance, each carrying its numeric `relevance`. Ties keep source order.
    function rank(items, term, limit) {
        const selected = root.select(items, term, limit);
        const results = [];
        for (let k = 0; k < selected.indices.length; k++) {
            const item = items[selected.indices[k]];
            results.push(Object.assign({}, item, { relevance: selected.relevances[k] }));
        }
        return results;
    }

    // Ranks `candidates` by `term` through a custom Relevance function.
    // `relevance(candidate, query, tokens, boundary)` returns a numeric
    // Relevance or null for no match; `toItem` maps a candidate to the Item
    // copied into the result. Ties keep source order.
    function rankBy(candidates, term, relevance, toItem, limit) {
        const query = normalize(term).trim();
        const max = limit ?? candidates.length;
        const results = [];
        const copy = candidate => Object.assign({}, toItem ? toItem(candidate) : candidate);
        if (!query) {
            const count = Math.min(max, candidates.length);
            for (let i = 0; i < count; i++)
                results.push(Object.assign(copy(candidates[i]), { relevance: 0 }));
            return results;
        }

        const tokens = root.tokenize(query);
        const boundary = root.boundary;
        const matches = [];
        for (let i = 0; i < candidates.length; i++) {
            const value = relevance(candidates[i], query, tokens, boundary);
            if (value === null)
                continue;
            matches.push({
                candidate: candidates[i],
                relevance: value,
                order: i
            });
        }
        matches.sort((a, b) => {
            if (a.relevance !== b.relevance)
                return a.relevance > b.relevance ? -1 : 1;
            return a.order - b.order;
        });
        const count = Math.min(max, matches.length);
        for (let k = 0; k < count; k++)
            results.push(Object.assign(copy(matches[k].candidate), { relevance: matches[k].relevance }));
        return results;
    }
}
