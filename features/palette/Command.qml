import QtQuick

QtObject {
    id: root

    property string title: ""
    property string alias: ""
    property var keywords: []
    property var icon: null
    property Component view: null

    signal run()
}
