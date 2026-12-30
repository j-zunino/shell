pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services

// Root fallback Source for inline calculation. Explicit `=` claims the palette
// exclusively; eligible bare queries offer a Fallback Item only when the
// palette consults it. Query interpretation, identity rules, metadata, empty
// messages and copy activation stay in this Source.
Source {
    id: root

    placeholder: "Calculate…"
    icon: Icons.calc
    statusMessage: {
        if (!root.consulted || root.sourceRole !== SourceRole.exclusive)
            return "";
        if (!root.expression)
            return "Type an expression, e.g. 1/3 + 2/5";
        if (Calculator.failed)
            return "Can't evaluate “" + root.expression + "”";
        return "";
    }

    // Claim exclusive `=` or fallback for bare queries; the palette decides
    // whether fallback is consulted and gates evaluation through `consulted`.
    sourceRole: {
        if (root.explicitQuery)
            return SourceRole.exclusive;
        if (root.term.length >= 3)
            return SourceRole.fallback;
        return SourceRole.none;
    }
    items: root.consulted && root.sourceRole !== SourceRole.none && root.item ? [root.item] : []
    loading: Calculator.busy

    readonly property string term: root.query.trim()
    readonly property bool explicitQuery: root.query.startsWith("=")
    // Query interpretation runs only while the palette consults this Source:
    // a bare query evaluates only when the palette falls through to fallback.
    readonly property string expression: {
        if (!root.consulted)
            return "";
        if (root.explicitQuery)
            return root.query.slice(1).trim();
        if (root.term.length >= 3)
            return root.term;
        return "";
    }
    readonly property bool allowIdentity: root.consulted && root.explicitQuery
    readonly property bool identityResult: {
        if (!Calculator.result)
            return false;
        const normalize = text => String(text ?? "").replace(/\s+/g, "");
        const formatted = Calculator.formatted || root.expression;
        if (normalize(formatted) === normalize(Calculator.result))
            return true;
        return Calculator.plainNumber(formatted) && Calculator.plainNumber(Calculator.result) && Number(formatted) === Number(Calculator.result);
    }
    readonly property var item: Calculator.result && (root.allowIdentity || !root.identityResult) ? ({
            id: "calc",
            title: Calculator.result,
            key: Matcher.normalize(Calculator.result),
            relevance: 0,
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
        Clipboard.copy(item?.value);
        return null;
    }

    Component {
        id: resultItem

        CalcDelegate {
            value: modelData.expression ?? ""
            result: modelData.title ?? ""
        }
    }
}
