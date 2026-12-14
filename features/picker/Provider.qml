import Quickshell

Scope {
    property string name: ""
    property string prefix: ""          // "" = default provider
    property bool enabled: true
    property string placeholder: ""
    property string icon: ""            // shown when there are no results
    property string actionLabel: "open" // footer hint for Enter

    // set by the window
    property bool active: false
    property string query: ""           // input without the prefix

    // set by the provider, synchronously or later:
    // [{ id, title, icon? }]
    property var results: []

    signal activated(var item)
}
