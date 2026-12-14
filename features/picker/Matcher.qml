pragma Singleton
import Quickshell

// TODO: AI Generated, will rewrite if its slop or replaced with dependency

Singleton {
    // Contract: items carry a lowercase `key`; returns a ranked, capped list.
    // Scores subsequences the way fzf does: word starts and runs of consecutive
    // characters rank high, gaps are penalised. Diacritics are folded so "cafe"
    // matches "café".
    function normalize(text) {
        const lowered = (text ?? "").toLowerCase();
        if (typeof lowered.normalize !== "function")
            return lowered;

        // V4 supports normalize(); the combining-mark range avoids \p{M} escapes.
        return lowered.normalize("NFD").replace(/[\u0300-\u036f]/g, "");
    }

    // -1 when `token` is not a subsequence of `text`, otherwise a relevance score.
    function scoreToken(token, text) {
        let matched = 0;
        let score = 0;
        let last = -2;
        let first = -1;

        for (let i = 0; i < text.length && matched < token.length; i++) {
            if (text[i] !== token[matched])
                continue;

            if (first < 0)
                first = i;

            score += 1;
            if (i === last + 1)
                score += 6;   // consecutive characters
            if (i === 0)
                score += 8;
            else
            // start of the key
            if (/[\s\-_./\\:]/.test(text[i - 1]))
                score += 5;   // start of a word

            last = i;
            matched++;
        }

        if (matched < token.length)
            return -1;

        // Penalise skipped characters, capped so long names still rank well.
        return score - Math.min(10, Math.floor((last - first + 1 - token.length) * 0.5));
    }

    function scoreItem(tokens, key) {
        let total = 0;
        for (const token of tokens) {
            const score = scoreToken(token, key);
            if (score < 0)
                return -1;

            total += score;
        }
        return total;
    }

    function filter(items, term, limit) {
        const query = normalize(term).trim();
        if (!query)
            return items.slice(0, limit);

        const tokens = query.split(/\s+/);
        const ranked = [];
        for (let i = 0; i < items.length; i++) {
            const score = scoreItem(tokens, normalize(items[i].key));
            if (score >= 0)
                ranked.push({
                    item: items[i],
                    score: score,
                    index: i
                });
        }

        // Ties keep the source order (stable sort by decorating with the index).
        ranked.sort((a, b) => b.score - a.score || a.index - b.index);
        return ranked.slice(0, limit).map(entry => entry.item);
    }
}
