import QtQuick
import Quickshell
import qs.config

// One contract for palette Sources: root sources and pushed Views share the
// same shape. A Source owns its presentation metadata, raw query
// interpretation, current selection, Items, loading, dynamic Source role,
// activation and entered lifecycle hook. A View is a Source with an optional
// preview sidepanel.
Scope {
    id: root

    // Presentation metadata, taken from the winning Source. Sources override
    // only what differs from these shared defaults.
    property string placeholder: "Search anything…"
    property var icon: Icons.search
    // Source-specific status message (e.g. watcher missing, list failed, empty
    // history). It takes precedence over the generic no-match message.
    property string statusMessage: ""
    // Optional preview sidepanel, shown only while results exist.
    property Component sidepanel: null
    // Fraction of the palette width used by the sidepanel.
    property real sidepanelWidth: PaletteStyle.sidepanelWidth

    // Raw palette input and current selection forwarded by the palette while
    // it consults this Source.
    property string query: ""
    property var currentItem: null
    // True while the palette consults this Source for the current query: root
    // Sources at the palette root, the active View, and fallback Sources only
    // when primary Sources yield no Items.
    property bool consulted: false

    property bool loading: false
    // Items: { id, title, key, relevance, icon?, glyph?, delegate?, ... }.
    // `key` must be Matcher.normalize'd; `relevance` is the numeric ranking
    // produced by the matcher helper; `delegate` is an optional Component
    // following PaletteDelegate's interface. Extra fields stay source-specific.
    property var items: []

    // Dynamic Source role claimed for the current query:
    // "none", "exclusive", "primary" or "fallback".
    property string sourceRole: SourceRole.primary

    // Generic no-match message computed from the raw query.
    readonly property string noMatchMessage: {
        const term = root.query.trim();
        return term ? "No matches for “" + term + "”" : "";
    }
    // Final empty-state message: the Source's status over the contract default.
    readonly property string emptyMessage: root.statusMessage || root.noMatchMessage

    // Fires when the Source becomes active (palette open, view push, dynamic
    // role activation), not on every query keystroke.
    signal entered

    // Activate an Item. Returns null when done (the palette closes), or a
    // Component creating the View Source to push.
    function activate(item) {
        return null;
    }
}
