import QtQuick
import Quickshell

// Root search applications source. Entries carry the palette item fields plus
// the desktop entry used for execution.
Scope {
    id: root

    property var desktopEntries: DesktopEntries.applications.values
    property bool built: false
    property var entries: []
    readonly property bool loading: settle.running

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

    onDesktopEntriesChanged: {
        if (root.built)
            settle.restart();
    }

    Component.onCompleted: root.rebuild()

    Timer {
        id: settle

        interval: 120
        onTriggered: root.rebuild()
    }
}
