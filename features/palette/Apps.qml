import QtQuick
import Quickshell

// Primary Source for desktop applications in the Command palette. Desktop
// entries are not enumerated or sorted until the palette first enters this
// Source; entries are mapped to Items carrying the entry used for execution.
Source {
    id: root

    // True once the palette has entered this Source: desktop entries are then
    // watched and rebuilds are debounced.
    property bool started: false
    // True once sourceItems holds a built snapshot.
    property bool built: false
    // Unfiltered app Items, sorted by name and rebuilt when entries change.
    property var sourceItems: []
    items: root.built ? Matcher.rank(root.sourceItems, root.query) : []
    loading: !root.built || settle.running

    onEntered: root.start()

    function start() {
        if (root.started)
            return;
        root.started = true;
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
        target: root.started ? DesktopEntries.applications : null

        function onValuesChanged() {
            settle.restart();
        }
    }

    Timer {
        id: settle

        interval: 120
        onTriggered: root.rebuild()
    }
}
