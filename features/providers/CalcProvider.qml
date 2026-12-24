pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.features.calculator
import qs.features.clipboard
import qs.features.picker

Provider {
    id: root

    prefix: "="
    icon: Icons.calc
    placeholder: "Calculate…"

    loading: Calculator.busy
    results: Calculator.result ? [
        {
            id: "calc",
            title: Calculator.result,
            key: Matcher.normalize(Calculator.result),
            expression: Calculator.formatted || Calculator.expression,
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

    // Copy one exact value from "a = b" or "a ≈ b", keeping equation solutions like "x = 2" whole.
    function clipboardValue(text) {
        const value = String(text).trim();
        const equation = value.match(/^(.*?)\s*(?:=|≈|approx\.)/);
        if (equation && /^[^\d\s()+\-*/^.,][^\s()+\-*/^.,]*$/.test(equation[1].trim()))
            return value;
        const parts = value.split(/\s*(?:=|≈|approx\.)\s*/);
        return parts[0] || parts[1] || value;
    }

    function sync() {
        if (Calculator.expression === root.query && !Calculator.failed)
            return;
        Calculator.evaluate(root.query);
    }

    onQueryChanged: root.sync()
    onSelected: root.sync()
    onActivated: item => Clipboard.copy(item.value)

    Component {
        id: resultItem

        PickerResult {
            value: modelData.expression ?? ""
            result: modelData.title ?? ""
        }
    }
}
