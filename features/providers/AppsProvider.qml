import Quickshell
import qs.features.picker

Provider {
    id: root

    property int limit: 50
    readonly property var entries: Array.from(DesktopEntries.applications.values).filter(e => !e.noDisplay).sort((a, b) => a.name.localeCompare(b.name)).map(e => ({
                id: "app:" + e.id,
                icon: e.icon,
                title: e.name,
                key: (e.name + " " + (e.comment ?? "")).toLowerCase(),
                entry: e
            }))

    name: "apps"
    placeholder: "Search anything…"
    icon: "system-search"
    results: Matcher.filter(entries, query, limit)
    onActivated: item => item.entry.execute()
}
