import QtQuick
import Quickshell

// Base contract for palette providers: a provider supplies matching results and
// handles selection/activation, while the palette owns query and currentItem.
Scope {
    id: root

    property string prefix: ""          // "" = default; longest matching prefix wins
    property bool enabled: true
    property string placeholder: ""
    property var icon: null             // input glyph override; null keeps default
    property string emptyMessage: ""    // shown even for an empty term
    property Component sidepanel: null  // shown only while results exist
    // Fraction of the palette width used by the sidepanel.
    property real sidepanelWidth: PaletteStyle.sidepanelWidth

    property string query: ""           // input without the provider prefix
    property var currentItem: null

    property bool loading: false
    // Entries: { id, title, key, icon?, glyph?, delegate?, ... }. `key` must be
    // Matcher.normalize'd; `delegate` is an optional Component following
    // PaletteDelegate's interface. Extra fields stay provider-specific.
    property var results: []

    signal entered
    signal activated(var item)
}
