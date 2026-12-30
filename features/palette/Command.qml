import QtQuick

// Searchable palette Command. Activation runs `run()` and closes the palette,
// or pushes `view` when one is supplied.
QtObject {
    id: root

    property string title: ""
    property string alias: ""
    property var keywords: []
    property var icon: null
    property Component view: null

    signal run()
}
