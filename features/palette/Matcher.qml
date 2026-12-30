pragma Singleton

import Quickshell

Singleton {
    id: root

    // Matches normalized keys against queries. The boundary table and
    // tokenization stay internal; callers pass keys and queries only.
    readonly property var engine: (function() {
        // ASCII characters treated as word boundaries:
        // whitespace and - _ . / \ :
        const boundary = [];
        for (let i = 0; i < 128; i++)
            boundary.push(0);
        for (const c of " \t\n\r\f\v-_./\\:")
            boundary[c.charCodeAt(0)] = 1;

        // Returns -1 when `token` (split into characters) is not a
        // subsequence of `text`, otherwise its Relevance. Native indexOf skips
        // non-matching characters faster than scanning them in JS.
        function tokenRelevance(token, text) {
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
            const penalty = Math.min(MAX_GAP_PENALTY,
                Math.floor(gap * GAP_PENALTY));
            return relevance - penalty;
        }

        function tokenize(query) {
            return query.split(/\s+/).map(part => part.split(""));
        }

        // Returns -1 when any token is not a subsequence of `key`,
        // otherwise the summed token Relevance.
        function tokensRelevance(key, tokens) {
            let total = 0;
            for (let t = 0; t < tokens.length; t++) {
                const relevance = tokenRelevance(tokens[t], key);
                if (relevance < 0)
                    return -1;
                total += relevance;
            }
            return total;
        }

        let cachedQuery = null;
        let cachedTokens = null;

        function tokensFor(query) {
            if (query === cachedQuery)
                return cachedTokens;
            cachedQuery = query;
            const term = root.normalize(query).trim();
            cachedTokens = term ? tokenize(term) : null;
            return cachedTokens;
        }

        function relevance(key, query) {
            const tokens = tokensFor(query);
            if (!tokens)
                return 0;
            return tokensRelevance(key, tokens);
        }

        // Selects `items` by `term` and returns the matched item indices and
        // Relevance values in ranked order. Every whitespace-separated token
        // must match as a subsequence; consecutive runs and word starts rank
        // higher, gaps are penalized, and ties keep source order. Items must
        // carry a normalized `key`.
        function select(items, term, limit) {
            const max = limit ?? items.length;
            const selected = {
                indices: [],
                relevances: []
            };
            const tokens = tokensFor(term);
            if (!tokens) {
                const count = Math.min(max, items.length);
                for (let i = 0; i < count; i++) {
                    selected.indices.push(i);
                    selected.relevances.push(0);
                }
                return selected;
            }

            // Parallel arrays avoid one object allocation per match, which
            // dominates matching cost on large Item sets.
            const indices = [];
            const relevances = [];
            for (let i = 0; i < items.length; i++) {
                const total = tokensRelevance(items[i].key, tokens);
                if (total >= 0) {
                    indices.push(i);
                    relevances.push(total);
                }
            }

            // Sort positions, not items, so ties can fall back to source order.
            const order = [];
            for (let k = 0; k < indices.length; k++)
                order.push(k);
            order.sort((a, b) => {
                return relevances[b] - relevances[a]
                    || indices[a] - indices[b];
            });

            const count = Math.min(max, order.length);
            for (let k = 0; k < count; k++) {
                selected.indices.push(indices[order[k]]);
                selected.relevances.push(relevances[order[k]]);
            }
            return selected;
        }

        return {
            relevance: relevance,
            select: select
        };
    })();

    // Sources must normalize Item keys once so matching never re-normalizes
    // Items per keystroke.
    function normalize(text) {
        const lowered = String(text ?? "").toLowerCase();
        if (!/[^\x00-\x7f]/.test(lowered))
            return lowered;
        if (typeof lowered.normalize !== "function")
            return lowered;

        return lowered.normalize("NFD").replace(/[\u0300-\u036f]/g, "");
    }

    // Returns the Relevance of a normalized `key` for `query`, or -1 when it
    // does not match. An empty query matches with Relevance 0.
    function relevance(key, query) {
        return root.engine.relevance(key, query);
    }

    // Selects `items` by `term` and returns the matched item indices and
    // Relevance values in ranked order. Ties keep source order.
    function select(items, term, limit) {
        return root.engine.select(items, term, limit);
    }

    function copyWithRelevance(item, relevance) {
        return Object.assign({}, item, { relevance: relevance });
    }

    // Compares matches by descending Relevance; returns 0 when equal.
    function compareRelevance(a, b) {
        if (a.relevance !== b.relevance)
            return a.relevance > b.relevance ? -1 : 1;
        return 0;
    }

    // Ranks `items` by `term` and returns up to `limit` Item copies ranked by
    // Relevance, each carrying its numeric `relevance`. Ties keep source order.
    function rank(items, term, limit) {
        const selected = root.select(items, term, limit);
        const ranked = [];
        for (let k = 0; k < selected.indices.length; k++) {
            ranked.push(root.copyWithRelevance(
                items[selected.indices[k]],
                selected.relevances[k]
            ));
        }
        return ranked;
    }

    // Ranks `candidates` by `term` through a custom Relevance function.
    // `relevance(candidate, query)` returns a numeric Relevance or null when
    // unmatched; `toItem` maps a candidate to the Item copied into the match.
    // Ties keep source order.
    function rankBy(candidates, term, relevance, toItem) {
        const query = root.normalize(term).trim();
        const ranked = [];
        const copy = candidate => toItem ? toItem(candidate) : candidate;
        if (!query) {
            for (let i = 0; i < candidates.length; i++) {
                ranked.push(root.copyWithRelevance(
                    copy(candidates[i]),
                    0
                ));
            }
            return ranked;
        }

        const matches = [];
        for (let i = 0; i < candidates.length; i++) {
            const value = relevance(candidates[i], query);
            if (value === null)
                continue;
            matches.push({
                candidate: candidates[i],
                relevance: value,
                order: i
            });
        }
        matches.sort((a, b) => {
            return root.compareRelevance(a, b) || a.order - b.order;
        });
        for (let k = 0; k < matches.length; k++) {
            ranked.push(root.copyWithRelevance(
                copy(matches[k].candidate),
                matches[k].relevance
            ));
        }
        return ranked;
    }
}
