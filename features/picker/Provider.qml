import QtQuick
import Quickshell

Scope {
    property string prefix: ""          // "" = default provider; a typed term starting with it selects this one
    property bool enabled: true         // false = the picker ignores this provider
    property string placeholder: ""     // FIX: Cant be seen when prefix is typed
    property var icon: null             // overrides the input glyph; null keeps the default
    property string emptyMessage: ""    // custom empty-state description, shown even for an empty term
    property real sidepanelWidth: 0.65  // sidepanel width as a fraction of the picker width
    property Component sidepanel: null  // content shown inside the picker's Sidepanel; null = no sidepanel

    // set by the window
    property string query: ""           // input without the prefix
    property var currentItem: null      // highlighted result, set by the picker
    property bool loading: false        // provider is fetching or rebuilding its results
    property var results: []            // set by the provider, synchronously: [{ id, title, key, icon?, delegate?, ... }] — key must be Matcher.normalize'd; delegate is an optional Component following PickerEntry's interface; extra fields are provider-specific

    signal selected                    // emitted by the picker when this provider becomes selected
    signal activated(var item)
}
