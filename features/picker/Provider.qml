import Quickshell

Scope {
    property string prefix: ""          // "" = default provider; a typed term starting with it selects this one
    property bool enabled: true         // false = the picker ignores this provider
    property string placeholder: ""

    // set by the window
    property string query: ""           // input without the prefix

    // set by the provider, synchronously or later:
    // [{ id, title, key, icon?, ... }] — key must be Matcher.normalize'd; extra fields are provider-specific
    property var results: []

    signal activated(var item)
}
