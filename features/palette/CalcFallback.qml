pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services

Scope {
    id: root

    property string expression: ""
    property bool allowIdentity: true

    readonly property bool loading: Calculator.busy
    readonly property bool identityResult: {
        if (!Calculator.result)
            return false;
        const normalize = text => String(text ?? "").replace(/\s+/g, "");
        const formatted = Calculator.formatted || root.expression;
        if (normalize(formatted) === normalize(Calculator.result))
            return true;
        return Calculator.plainNumber(formatted) && Calculator.plainNumber(Calculator.result) && Number(formatted) === Number(Calculator.result);
    }
    readonly property string emptyMessage: {
        if (!root.expression.trim())
            return "Type an expression, e.g. 1/3 + 2/5";
        if (Calculator.failed)
            return "Can't evaluate “" + root.expression + "”";
        return "";
    }
    readonly property var item: Calculator.result && (root.allowIdentity || !root.identityResult) ? ({
            id: "calc",
            title: Calculator.result,
            key: Matcher.normalize(Calculator.result),
            expression: Calculator.formatted || Calculator.expression,
            value: root.clipboardValue(Calculator.result),
            delegate: resultItem
        }) : null

    onExpressionChanged: root.sync()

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
        if (Calculator.expression === root.expression && !Calculator.failed)
            return;
        Calculator.evaluate(root.expression);
    }

    function activate(item) {
        Clipboard.copy(item.value);
    }

    Component {
        id: resultItem

        CalcDelegate {
            value: modelData.expression ?? ""
            result: modelData.title ?? ""
        }
    }
}
