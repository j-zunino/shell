pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool running: proc.running

    signal wiped

    function wipe() {
        if (proc.running)
            return;
        proc.exited = false;
        proc.exitCode = 0;
        proc.running = true;
    }

    Process {
        id: proc

        command: ["cliphist", "wipe"]

        property bool exited: false
        property int exitCode: 0

        onExited: code => {
            proc.exited = true;
            proc.exitCode = code;
            if (code !== 0) {
                console.warn("ClipboardWipe: cliphist wipe failed with exit code", code);
                return;
            }
            Cache.clear("clipboard");
            root.wiped();
        }

        onRunningChanged: {
            // A failed start never emits exited.
            if (!running && !proc.exited)
                console.warn("ClipboardWipe: cliphist wipe failed to start");
        }
    }
}
