import Quickshell

Scope {
    property string prefix: ""          // "" = default provider; a typed term starting with it selects this one
    property bool enabled: true         // false = the picker ignores this provider
    property string placeholder: ""     // FIX: Cant be seen when prefix is typed
    property var icon: null             // overrides the input glyph; null keeps the default
    property string emptyMessage: ""    // custom empty-state description, shown even for an empty term

    // set by the window
    property string query: ""           // input without the prefix
    property bool loading: false        // provider is fetching or rebuilding its results
    property bool active: false         // set by the picker: true while this provider is the selected one
    property var results: []            // set by the provider, synchronously: [{ id, title, key, icon?, ... }] — key must be Matcher.normalize'd; extra fields are provider-specific

    signal activated(var item)
}
