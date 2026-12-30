import QtQuick
import Quickshell
import qs.config

Scope {
    id: root

    property string placeholder: "Search anything…"
    property var icon: Icons.search
    property string statusMessage: ""
    property Component sidepanel: null
    property real sidepanelWidth: PaletteStyle.sidepanelWidth

    property string query: ""
    property var currentItem: null

    property bool loading: false
    // Items: { id, title, key, relevance, icon?, glyph?, delegate?, ... } built
    // via ItemFactory.create; `key` is the normalized title and `relevance` is
    // the numeric ranking from the matcher. `delegate` is an optional Component
    // following PaletteDelegate's interface. Extra fields stay source-specific.
    property var items: []

    property string sourceRole: SourceRole.primary

    readonly property string noMatchMessage: {
        const term = root.query.trim();
        return term ? "No matches for “" + term + "”" : "";
    }
    readonly property string emptyMessage: root.statusMessage || root.noMatchMessage

    // Fires when the Source becomes active (palette open, view push, dynamic
    // role activation), not on every query keystroke.
    signal entered

    function sourceRoleFor(query) {
        return root.sourceRole;
    }

    function activate(item) {
        return null;
    }
}
