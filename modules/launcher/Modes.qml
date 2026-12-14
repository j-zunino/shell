pragma Singleton
import Quickshell

Singleton {
    readonly property var prefixes: ({
            "=": "math"
        })
    readonly property string placeholder: "Search anything…"
    readonly property int limit: 50

    function modeOf(q) {
        return prefixes[q.charAt(0)] ?? "apps";
    }
    function termOf(q) {
        return modeOf(q) === "apps" ? q : q.slice(1).trim();
    }

    function iconOf(q) {
        switch (modeOf(q)) {
        default:
            return "system-search";
        }
    }

    function hintsOf() {
        return [
            {
                keys: ["↑", "↓"],
                label: "navigate"
            },
            {
                keys: ["↵"],
                label: "open"
            },
            {
                keys: ["esc"],
                label: "close"
            }
        ];
    }

    // ---- cached sources: rebuilt only when their data changes ----
    readonly property var appItems: Array.from(DesktopEntries.applications.values).filter(e => !e.noDisplay).sort((a, b) => a.name.localeCompare(b.name)).map(e => ({
                id: "app:" + e.id,
                icon: e.icon,
                title: e.name,
                subtitle: e.comment ?? "",
                key: (e.name + " " + (e.comment ?? "")).toLowerCase(),
                run: () => e.execute()
            }))

    function resolve(q) {
        const t = termOf(q);
        switch (modeOf(q)) {
        default:
            return Matcher.filter(appItems, t, limit);
        }
    }
}
