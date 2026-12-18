import QtQuick
import Quickshell
import qs.config
import qs.features.calculator
import qs.features.picker

Provider {
    id: root

    function clipboardValue(text) {
        const value = String(text);
        return value.replace(/^\s*(?:≈|approx\.)\s*/, "") || value;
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
            value: root.clipboardValue(Calculator.result)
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
    onActivated: item => Quickshell.execDetached(["wl-copy", "--", item.value])

    // TODO: Instead allow to override ListView or the ListView item
    sidepanel: Component {
        PickerResult {
            value: Calculator.expression
            result: Calculator.result
            anchors.fill: parent
        }
    }

    sidepanelWidth: 1.0
}
