pragma Singleton
import Quickshell

Singleton {
    // Contract: items carry a lowercase `key`; returns a ranked, capped list.
    // Swap the body for fuzzy matching later; nothing else changes.
    function filter(items, term, limit) {
        const t = term.trim().toLowerCase();
        if (!t)
            return items.slice(0, limit);

        const starts = [];
        const contains = [];
        for (const it of items) {
            const i = it.key.indexOf(t);
            if (i === 0)
                starts.push(it);
            else if (i > 0)
                contains.push(it);
            if (starts.length >= limit)
                break;
        }
        return starts.concat(contains).slice(0, limit);
    }
}
