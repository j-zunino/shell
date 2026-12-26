pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.features.picker
import qs.services

Source {
    id: root

    loading: Calculator.busy
    match: parsed => root.calcItems
    emptyMessage: {
        if (!root.query.trim())
            return "Type an expression, e.g. 1/3 + 2/5";
        if (Calculator.failed)
            return "Can't evaluate “" + root.query + "”";
        return "";
    }
    readonly property var calcItems: {
        if (!Calculator.result)
            return [];
        const value = root.clipboardValue(Calculator.result);
        return [{
            id: "calc",
            title: Calculator.result,
            expression: Calculator.formatted || Calculator.expression,
            value: value,
            delegate: resultItem,
            actions: [{
                id: "copy",
                label: "Copy",
                run: ctx => {
                    ctx.close();
                    Clipboard.copy(value);
                }
            }]
        }];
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

    function activate() {
        root.sync();
    }

    Component {
        id: resultItem

        PickerResult {
            value: modelData.expression ?? ""
            result: modelData.title ?? ""
        }
    }
}
