pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    property string expression: ""
    property string formatted: ""
    property string result: ""
    property bool failed: false
    property int requestId: 0
    readonly property bool busy: debounce.running || proc.running

    function evaluate(expr) {
        const value = String(expr ?? "");
        root.expression = value;
        root.formatted = "";
        root.result = "";
        root.failed = false;
        root.requestId += 1;
        proc.retry = false;

        if (!value.trim()) {
            root.cancel();
            return;
        }

        const cached = Cache.getText("calc", value);
        if (cached !== undefined) {
            root.cancel();
            root.apply(value, cached);
            return;
        }

        debounce.restart();
    }

    function cancel() {
        debounce.stop();
        proc.retry = false;
        if (proc.running)
            proc.running = false;
    }

    function trigger() {
        const expr = root.expression;
        if (!expr.trim())
            return;

        const cached = Cache.getText("calc", expr);
        if (cached !== undefined) {
            root.apply(expr, cached);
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
        proc.runId = root.requestId;
        proc.expr = expr;
        proc.output = "";
        proc.streamDone = false;
        proc.exited = false;
        proc.exitCode = 0;
        proc.retry = false;
        proc.command = ["qalc", "-s", "mulsign 1; fractions dual", "--", expr];
        proc.running = true;
    }

    // qalc prints "formatted input = result", "input ≈ result" without an exact form, or the
    // formatted input on its own line followed by the solved result (relations, equations).
    function parse(output) {
        const lines = String(output)
            .split("\n")
            .map(line => line.trim())
            .filter(line => line && !/^warning:/i.test(line));
        if (!lines.length || lines.some(line => /^error:/i.test(line)))
            return null;

        if (lines.length > 1)
            return {
                formatted: lines[0],
                result: lines.slice(1).join(" ")
            };

        const match = lines[0].match(/^(.*?)\s*(?:=|≈|approx\.)\s*(.+)$/);
        if (match)
            return {
                formatted: match[1].trim(),
                result: match[2].trim()
            };

        return {
            formatted: "",
            result: lines[0]
        };
    }

    function apply(expr, output) {
        const parsed = root.parse(output);
        const input = String(expr);
        if (!parsed || !parsed.result || parsed.result.replace(/\s+/g, "") === input.replace(/\s+/g, "")) {
            root.formatted = "";
            root.result = "";
            root.failed = true;
            return false;
        }

        root.formatted = parsed.formatted || input;
        root.result = parsed.result;
        root.failed = false;
        return true;
    }

    function settle() {
        if (!proc.exited || !proc.streamDone)
            return;

        if (proc.retry) {
            proc.retry = false;
            if (!debounce.running)
                root.trigger();
            return;
        }

        if (proc.runId !== root.requestId)
            return;

        if (proc.exitCode !== 0) {
            root.formatted = "";
            root.result = "";
            root.failed = true;
            return;
        }

        if (root.apply(proc.expr, proc.output))
            Cache.putText("calc", proc.expr, proc.output);
    }

    Timer {
        id: debounce

        interval: 120
        onTriggered: root.trigger()
    }

    Process {
        id: proc

        property string expr: ""
        property int runId: 0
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
            if (!running && !proc.exited && !proc.streamDone && !proc.retry && proc.runId === root.requestId) {
                root.formatted = "";
                root.result = "";
                root.failed = true;
            }
        }
    }
}
