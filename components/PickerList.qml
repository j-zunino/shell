import QtQuick
import qs.config

ListView {
    id: root

    property int rowHeight: 48
    property int selectedIndex: 0
    signal activated(int index)

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    reuseItems: true
    highlightMoveDuration: 0
    currentIndex: selectedIndex
    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

    delegate: PickerRow {
        required property var modelData
        required property int index

        width: ListView.view.width
        height: root.rowHeight
        icon: modelData.icon ?? ""
        title: modelData.title
        subtitle: modelData.subtitle ?? ""
        badge: modelData.badge ?? ""
        selected: index === root.selectedIndex
        onClicked: root.activated(index)
    }
}
