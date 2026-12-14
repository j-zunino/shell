import Quickshell

Scope {
    property string prefix: ""          // "" = default provider
    property bool enabled: true
    property string placeholder: ""

    // set by the window
    property string query: ""           // input without the prefix

    // set by the provider, synchronously or later:
    // [{ id, title, key, icon?, ... }] — key is required by Matcher; extra fields are provider-specific
    property var results: []

    signal activated(var item)
}
