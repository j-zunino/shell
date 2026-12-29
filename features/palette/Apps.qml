import QtQuick
import Quickshell

// Root search application Source. Desktop entries are not enumerated or sorted
// until the palette first enters the Source; entries are mapped to Items
// carrying the entry used for execution.
Source {
    id: root

    property bool built: false
    property bool requested: false
    // Unfiltered app Items, sorted by name and rebuilt when entries change.
    property var sourceItems: []
    items: root.built ? Matcher.rank(root.sourceItems, root.query) : []
    loading: !root.built || settle.running

    onEntered: root.ensureBuilt()

    function ensureBuilt() {
        if (root.requested)
            return;
        root.requested = true;
        settle.restart();
    }

    function rebuild() {
        root.sourceItems = Array.from(DesktopEntries.applications.values)
            .filter(entry => !entry.noDisplay)
            .sort((a, b) => a.name.localeCompare(b.name))
            .map(entry => ({
                id: "app:" + entry.id,
                icon: entry.icon,
                title: entry.name,
                key: Matcher.normalize(entry.name),
                entry: entry
            }));
        root.built = true;
    }

    function activate(item) {
        item?.entry?.execute();
        return null;
    }

    Connections {
        target: root.requested ? DesktopEntries.applications : null

        function onValuesChanged() {
            if (root.requested)
                settle.restart();
        }
    }

    Timer {
        id: settle

        interval: 120
        onTriggered: root.rebuild()
    }
}
