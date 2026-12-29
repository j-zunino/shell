import QtQuick
import Quickshell

// Root search application source. Desktop entries are mapped to palette items
// carrying the entry used for execution.
Scope {
    id: root

    property var desktopEntries: DesktopEntries.applications.values
    property bool built: false
    property var items: []
    readonly property bool loading: settle.running

    function rebuild() {
        root.built = true;
        root.items = Array.from(root.desktopEntries)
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
