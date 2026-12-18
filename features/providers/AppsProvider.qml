import QtQuick
import Quickshell
import qs.features.picker

Provider {
    id: root

    property int limit: 50
    property var entries: []
    property bool built: false

    property var desktopEntries: DesktopEntries.applications.values
    onDesktopEntriesChanged: if (built)
        settle.restart()

    property Timer settle: Timer {
        interval: 120
        onTriggered: root.rebuild()
    }

    function rebuild() {
        built = true;
        entries = Array.from(DesktopEntries.applications.values).filter(e => !e.noDisplay).sort((a, b) => a.name.localeCompare(b.name)).map(e => ({
                    id: "app:" + e.id,
                    icon: e.icon,
                    title: e.name,
                    key: Matcher.normalize(e.name),
                    entry: e
                }));
    }

    onActiveChanged: if (active && !built)
        rebuild()

    placeholder: "Search anything…"
    loading: settle.running
    results: Matcher.filter(entries, query, limit)
    onActivated: item => item.entry.execute()
}
