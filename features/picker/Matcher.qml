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

    // Normalize item keys once when items are built so matching never
    // re-normalizes entries per keystroke.
    function normalize(text) {
        const lowered = String(text ?? "").toLowerCase();
        if (!/[^\x00-\x7f]/.test(lowered))
            return lowered;
        if (typeof lowered.normalize !== "function")
            return lowered;

        return lowered.normalize("NFD").replace(/[\u0300-\u036f]/g, "");
    }

    // Builds the cached representation used by rank(): the normalized title and
    // each keyword stay separate so matching never concatenates fields.
    function prepare(items) {
        const list = Array.from(items ?? []);
        const prepared = [];
        for (const item of list) {
            const keys = [];
            if (item?.title !== undefined)
                keys.push(root.normalize(item.title));

            const keywords = item?.keywords;
            if (Array.isArray(keywords)) {
                for (const keyword of keywords)
                    keys.push(root.normalize(keyword));
            } else if (keywords) {
                keys.push(root.normalize(keywords));
            }

            prepared.push({
                item: item,
                keys: keys
            });
        }
        return prepared;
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

    // Filters `prepared` entries (see prepare()) by `term` and returns up to
    // `limit` results ranked by relevance. Every whitespace-separated token must
    // match as a subsequence; each field (title, keywords) is scored on its own
    // and the best score wins. Ties keep source order.
    function rank(prepared, term, limit) {
        const query = root.normalize(term).trim();
        const list = prepared ?? [];
        const max = limit ?? list.length;

        if (!query) {
            const count = Math.min(max, list.length);
            const items = [];
            const scores = [];
            const indices = [];
            for (let i = 0; i < count; i++) {
                items.push(list[i].item);
                scores.push(0);
                indices.push(i);
            }
            return { items: items, scores: scores, indices: indices };
        }

        const tokens = query.split(/\s+/).map(part => part.split(""));
        const boundary = root.boundary;

        // Parallel arrays avoid one object allocation per match, which
        // dominates rank cost on large result sets.
        const matchedIndices = [];
        const scores = [];
        for (let i = 0; i < list.length; i++) {
            const keys = list[i].keys ?? [];
            let best = -1;
            for (let k = 0; k < keys.length; k++) {
                const key = keys[k];
                let total = 0;
                let matched = true;
                for (let t = 0; t < tokens.length; t++) {
                    const score = root.scoreToken(tokens[t], key, boundary);
                    if (score < 0) {
                        matched = false;
                        break;
                    }
                    total += score;
                }
                if (matched && total > best)
                    best = total;
            }
            if (best >= 0) {
                matchedIndices.push(i);
                scores.push(best);
            }
        }

        // Sort positions, not items, so ties can fall back to source order.
        const order = [];
        for (let k = 0; k < matchedIndices.length; k++)
            order.push(k);
        order.sort((a, b) => scores[b] - scores[a] || matchedIndices[a] - matchedIndices[b]);

        const count = Math.min(max, order.length);
        const items = [];
        const resultScores = [];
        const indices = [];
        for (let k = 0; k < count; k++) {
            const position = order[k];
            items.push(list[matchedIndices[position]].item);
            resultScores.push(scores[position]);
            indices.push(matchedIndices[position]);
        }
        return { items: items, scores: resultScores, indices: indices };
    }
}
