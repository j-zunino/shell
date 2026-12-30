pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services

// Root fallback Source for inline calculation. Explicit `=` takes the palette
// exclusively; eligible bare queries offer a Fallback Item only when the
// palette consults it. Query interpretation, identity rules, metadata, empty
// messages and copy activation stay in this Source.
Source {
    id: root

    placeholder: "Calculate…"
    icon: Icons.calc
    statusMessage: {
        if (root.sourceRole !== SourceRole.exclusive)
            return "";
        if (!root.expression)
            return "Type an expression, e.g. 1/3 + 2/5";
        if (Calculator.failed)
            return "Can't evaluate “" + root.expression + "”";
        return "";
    }

    readonly property string term: root.termFor(root.query)
    readonly property bool explicitQuery: root.isExplicit(root.query)
    readonly property string expression: {
        if (root.explicitQuery)
            return root.query.slice(1).trim();
        if (root.term.length >= 3)
            return root.term;
        return "";
    }
    readonly property bool allowIdentity: root.explicitQuery
    readonly property bool identityResult: {
        if (!Calculator.result)
            return false;
        const normalize = text => String(text ?? "").replace(/\s+/g, "");
        const formatted = Calculator.formatted || root.expression;
        if (normalize(formatted) === normalize(Calculator.result))
            return true;
        return Calculator.plainNumber(formatted) && Calculator.plainNumber(Calculator.result) && Number(formatted) === Number(Calculator.result);
    }
    readonly property var item: {
        if (!Calculator.result ||
            (!root.allowIdentity && root.identityResult))
            return null;
        return ItemFactory.create({
            id: "calc",
            title: Calculator.result,
            relevance: 0,
            expression: Calculator.formatted || Calculator.expression,
            value: root.clipboardValue(Calculator.result),
            delegate: resultItem
        });
    }

    // Take exclusive `=` or fallback for eligible bare queries.
    sourceRole: root.sourceRoleFor(root.query)
    items: root.sourceRole !== SourceRole.none && root.item ? [root.item] : []
    loading: Calculator.busy

    onExpressionChanged: root.sync()

    function isExplicit(query) {
        return String(query ?? "").startsWith("=");
    }

    function termFor(query) {
        return String(query ?? "").trim();
    }

    function sourceRoleFor(query) {
        if (root.isExplicit(query))
            return SourceRole.exclusive;
        if (root.termFor(query).length >= 3)
            return SourceRole.fallback;
        return SourceRole.none;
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
