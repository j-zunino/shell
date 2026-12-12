pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool loading: false
    property var entries: []          // [{ id, text }]

    function reload() {
        if (proc.running)
            return;
        loading = true;
        proc.running = true;
    }

    function copy(id) {
        Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", String(id)]);
    }

    Process {
        id: proc
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.entries = text.split("\n").filter(l => l && l.indexOf("\t") > 0).map(l => {
                    const t = l.indexOf("\t");
                    return {
                        id: l.slice(0, t),
                        text: l.slice(t + 1)
                    };
                }).filter(e => !e.text.startsWith("[[ binary data")).slice(0, 300);
                root.loading = false;
            }
        }
    }
}
