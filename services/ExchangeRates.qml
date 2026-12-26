pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Refreshes qalc's exchange rates in a process that outlives the picker.
Singleton {
    id: root

    property bool running: proc.running
    property var callback: null

    signal finished(bool ok)

    function refresh(done) {
        if (proc.running) {
            if (done)
                done(false);
            return;
        }
        root.callback = done ?? null;
        proc.output = "";
        proc.outDone = false;
        proc.errDone = false;
        proc.exited = false;
        proc.exitCode = 0;
        proc.running = true;
    }

    function complete() {
        if (!proc.exited || !proc.outDone || !proc.errDone)
            return;

        const ok = proc.exitCode === 0 && !/^\s*error:/im.test(proc.output);
        const done = root.callback;
        root.callback = null;
        if (done)
            done(ok);
        root.finished(ok);
    }

    function failStart() {
        const done = root.callback;
        root.callback = null;
        if (done)
            done(false);
        root.finished(false);
    }

    Process {
        id: proc

        // qalc enters interactive mode if stdin stays open.
        command: ["sh", "-c", "exec qalc -e < /dev/null"]

        property string output: ""
        property bool outDone: false
        property bool errDone: false
        property bool exited: false
        property int exitCode: 0

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                proc.output += text;
                proc.outDone = true;
                root.complete();
            }
        }

        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                proc.output += text;
                proc.errDone = true;
                root.complete();
            }
        }

        onExited: code => {
            proc.exited = true;
            proc.exitCode = code;
            root.complete();
        }

        onRunningChanged: {
            // A failed start never emits exited.
            if (!running && !proc.exited)
                root.failStart();
        }
    }
}
