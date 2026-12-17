pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// QIcon theme lookups inspect every directory in hicolor's index on NixOS
// (~25ms per unique icon on the GUI thread). Resolve icons once with find
Singleton {
    id: root

    property var paths: ({})

    readonly property var preference: ["/24x24/apps/", "/scalable/apps/", "/32x32/apps/", "/48x48/apps/", "/64x64/apps/", "/128x128/apps/", "/256x256/apps/", "/24x24/", "/scalable/"]

    function rank(p) {
        const i = preference.findIndex(dir => p.includes(dir));
        return i < 0 ? preference.length : i;
    }

    function path(name) {
        if (!name)
            return "";
        const file = name.startsWith("/") ? name : paths[name];
        return file ? "file://" + file : "";
    }

    Process {
        running: true
        command: ["sh", "-c", "IFS=:; for base in \"${XDG_DATA_HOME:-$HOME/.local/share}\" $XDG_DATA_DIRS; do d=\"$base/icons/hicolor\"; [ -d \"$d\" ] && find -L \"$d\" -type f \\( -name '*.png' -o -name '*.svg' \\) 2>/dev/null; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const map = {};
                for (const line of text.split("\n")) {
                    const file = line.slice(line.lastIndexOf("/") + 1);
                    const dot = file.lastIndexOf(".");
                    if (dot <= 0)
                        continue;
                    const name = file.slice(0, dot);
                    if (!map[name] || root.rank(line) < root.rank(map[name]))
                        map[name] = line;
                }
                root.paths = map;
            }
        }
    }
}
