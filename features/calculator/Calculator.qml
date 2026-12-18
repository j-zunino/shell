pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    property string expression: ""
    property string result: ""
    property bool failed: false
    readonly property bool busy: debounce.running || proc.running

    function evaluate(expr) {
        const value = String(expr ?? "");
        root.expression = value;
        root.result = "";
        root.failed = false;
        proc.retry = false;

        if (!value.trim()) {
            debounce.stop();
            if (proc.running)
                proc.running = false;
            return;
        }

        const cached = Cache.getText("calc", value);
        if (cached !== undefined) {
            debounce.stop();
            if (proc.running)
                proc.running = false;
            root.result = cached;
            return;
        }

        debounce.restart();
    }

    function trigger() {
        const expr = root.expression;
        if (!expr.trim())
            return;

        const cached = Cache.getText("calc", expr);
        if (cached !== undefined) {
            root.result = cached;
            root.failed = false;
            return;
        }

        if (proc.running) {
            proc.retry = true;
            proc.running = false;
            return;
        }

        root.start(expr);
    }

    function start(expr) {
        proc.expr = expr;
        proc.output = "";
        proc.streamDone = false;
        proc.exited = false;
        proc.exitCode = 0;
        proc.retry = false;
        proc.command = ["qalc", "-t", expr];
        proc.running = true;
    }

    function settle() {
        if (!proc.exited || !proc.streamDone)
            return;

        if (proc.retry) {
            proc.retry = false;
            if (!debounce.running && proc.expr === root.expression)
                root.trigger();
            return;
        }

        if (proc.expr !== root.expression)
            return;

        const output = proc.output.trim();
        if (proc.exitCode !== 0 || !output || /(?:^|\n)\s*error:/i.test(output)) {
            root.result = "";
            root.failed = true;
            return;
        }

        root.result = output;
        root.failed = false;
        Cache.putText("calc", proc.expr, output);
    }

    Timer {
        id: debounce

        interval: 120
        onTriggered: root.trigger()
    }

    Process {
        id: proc

        property string expr: ""
        property string output: ""
        property bool streamDone: false
        property bool exited: false
        property int exitCode: 0
        property bool retry: false

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                proc.output = text;
                proc.streamDone = true;
                root.settle();
            }
        }

        onExited: code => {
            proc.exited = true;
            proc.exitCode = code;
            root.settle();
        }

        onRunningChanged: {
            // A failed start never emits exited; treat it as a failed evaluation.
            if (!running && !proc.exited && !proc.streamDone && !proc.retry && proc.expr === root.expression) {
                root.result = "";
                root.failed = true;
            }
        }
    }
}
