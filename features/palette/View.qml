import QtQuick
import Quickshell

// Base contract for palette views: a view owns its query, results and
// preview sidepanel, while the palette forwards input and selection to it.
Scope {
    id: root

    property string placeholder: ""
    property var icon: null             // input glyph override; null keeps default
    property string emptyMessage: ""    // shown even for an empty query
    property Component sidepanel: null  // shown only while results exist
    // Fraction of the palette width used by the sidepanel.
    property real sidepanelWidth: PaletteStyle.sidepanelWidth

    property string query: ""
    property var currentItem: null

    property bool loading: false
    // Items: { id, title, key, icon?, glyph?, delegate?, ... }. `key` must be
    // Matcher.normalize'd; `delegate` is an optional Component following
    // PaletteDelegate's interface. Extra fields stay view-specific.
    property var results: []

    signal entered
    signal activated(var item)
}
