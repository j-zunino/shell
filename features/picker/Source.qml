import QtQuick
import Quickshell

// Base contract for a picker result source. Static sources expose `items`;
// dynamic sources set `match(parsed)` instead. The picker owns input, selection
// and actions, and calls `activate()` when the source's mode is entered.
Scope {
    id: root

    property var items: []
    property var match: null          // parsed => [item] built from the typed input
    property bool loading: false
    property string emptyMessage: ""
    property int limit: 50            // 0 = unlimited

    property string query: ""         // input text after the mode prefix, set by the picker
    property var currentItem: null    // selected item, set by the picker

    // Normalized keys are built with the items so matching never re-normalizes
    // entries on every keystroke.
    property var prepared: []
    onItemsChanged: root.prepared = Matcher.prepare(root.items)
    Component.onCompleted: root.prepared = Matcher.prepare(root.items)

    function activate() {}
}
