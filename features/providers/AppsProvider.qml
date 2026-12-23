import QtQuick
import Quickshell
import qs.features.picker

Provider {
    id: root

    property int limit: 50

    placeholder: "Search anything…"

    property var desktopEntries: DesktopEntries.applications.values
    property bool built: false
    property var entries: []

    loading: settle.running
    results: Matcher.filter(root.entries, root.query, root.limit)

    function rebuild() {
        root.built = true;
        root.entries = Array.from(root.desktopEntries)
            .filter(entry => !entry.noDisplay)
            .sort((a, b) => a.name.localeCompare(b.name))
            .map(entry => ({
                id: "app:" + entry.id,
                icon: entry.icon,
                title: entry.name,
                key: Matcher.normalize(entry.name),
                entry: entry
            }));
    }

    onSelected: {
        if (!root.built)
            root.rebuild();
    }

    onDesktopEntriesChanged: {
        if (root.built)
            settle.restart();
    }

    onActivated: item => item.entry.execute()

    Timer {
        id: settle

        interval: 120
        onTriggered: root.rebuild()
    }
}
