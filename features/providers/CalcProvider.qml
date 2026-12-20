import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.features.calculator
import qs.features.picker

Provider {
    id: root

    property string copyError: ""

    // Copy the exact value, dropping any approximation suffix (or leading marker).
    function clipboardValue(text) {
        const value = String(text).trim();
        const parts = value.split(/\s*(?:≈|approx\.)\s*/);
        return parts[0] || parts[1] || value;
    }

    function copy(text) {
        if (!text)
            return;
        root.copyError = "";
        copyProc.command = ["wl-copy", "--", text];
        copyProc.running = true;
    }

    prefix: "="
    icon: Icons.calc
    placeholder: "Calculate…"
    loading: Calculator.busy

    results: Calculator.result ? [
        {
            id: "calc",
            title: Calculator.result,
            key: Matcher.normalize(Calculator.result),
            glyph: Icons.calc,
            expression: Calculator.expression,
            value: root.clipboardValue(Calculator.result),
            delegate: resultItem
        }
    ] : []

    emptyMessage: {
        if (!root.query.trim())
            return "Type an expression, e.g. 1/3 + 2/5";
        if (Calculator.failed)
            return "Can't evaluate “" + root.query + "”";
        return "";
    }

    onQueryChanged: Calculator.evaluate(root.query)
    onSelected: Calculator.evaluate(root.query)
    onActivated: item => root.copy(item.value)

    Process {
        id: copyProc

        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: root.copyError = text.trim()
        }

        onExited: code => {
            if (code !== 0)
                console.warn("CalcProvider: wl-copy failed with exit code", code, root.copyError);
        }
    }

    Component {
        id: resultItem

        PickerResult {
            value: modelData.expression ?? ""
            result: modelData.title ?? ""
        }
    }
}
