pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool running: proc.running
    property string error: ""
    property var pending: null

    function copy(text) {
        const value = String(text ?? "");
        if (!value)
            return;
        root.enqueue(["wl-copy", "--", value]);
    }

    function copyEntry(id) {
        if (!id)
            return;
        root.enqueue([
            "sh",
            "-c",
            "tmp=$(mktemp) || exit 1; trap 'rm -f \"$tmp\"' EXIT; cliphist decode \"$1\" > \"$tmp\" && wl-copy < \"$tmp\"",
            "sh",
            String(id)
        ]);
    }

    function enqueue(command) {
        if (proc.running) {
            root.pending = command;
            return;
        }
        root.start(command);
    }

    function start(command) {
        root.error = "";
        proc.command = command;
        proc.running = true;
    }

    Process {
        id: proc

        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: root.error = text.trim()
        }

        onExited: code => {
            if (code !== 0)
                console.warn("Clipboard: copy failed with exit code", code, root.error);

            const next = root.pending;
            root.pending = null;
            if (next)
                root.start(next);
        }
    }
}
