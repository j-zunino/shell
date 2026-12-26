import QtQuick
import Quickshell
import qs.features.picker

Source {
    id: root

    property var desktopEntries: DesktopEntries.applications.values
    property bool built: false

    limit: 50
    loading: settle.running

    function rebuild() {
        root.built = true;
        root.items = Array.from(root.desktopEntries)
            .filter(entry => !entry.noDisplay)
            .sort((a, b) => a.name.localeCompare(b.name))
            .map(entry => ({
                id: "app:" + entry.id,
                icon: entry.icon,
                title: entry.name,
                entry: entry,
                actions: [{
                    id: "launch",
                    label: "Launch",
                    run: ctx => {
                        ctx.close();
                        entry.execute();
                    }
                }]
            }));
    }

    function activate() {
        if (!root.built)
            root.rebuild();
    }

    onDesktopEntriesChanged: {
        if (root.built)
            settle.restart();
    }

    Timer {
        id: settle

        interval: 120
        onTriggered: root.rebuild()
    }
}
