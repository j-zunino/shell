pragma ComponentBehavior: Bound

import QtQuick
import qs.config

ListView {
    id: root

    property int rowHeight: 48
    property int selectedIndex: 0
    property bool hoverEnabled: true
    property point _hoverAnchor: Qt.point(0, 0)
    property bool _hoverAnchored: false
    signal activated(int index)

    // Suppress hover until the pointer actually moves. Whatever motion event first
    // arrives after a reset only sets the anchor, so a window reopened under a
    // stationary cursor does not highlight the row underneath it.
    function resetHover() {
        hoverEnabled = false;
        _hoverAnchored = false;
    }

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    reuseItems: true
    highlightMoveDuration: 0
    currentIndex: selectedIndex
    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

    onModelChanged: resetHover()

    HoverHandler {
        onPointChanged: {
            if (root.hoverEnabled)
                return;

            const p = point.position;
            if (!root._hoverAnchored) {
                root._hoverAnchor = p;
                root._hoverAnchored = true;
                return;
            }

            if (Math.abs(p.x - root._hoverAnchor.x) > 0.5 || Math.abs(p.y - root._hoverAnchor.y) > 0.5)
                root.hoverEnabled = true;
        }
    }

    delegate: Loader {
        id: cell
        required property var modelData
        required property int index

        width: ListView.view.width
        // New row kinds (image, math…): add a Component and pick it by modelData.type.
        sourceComponent: textRow

        property Component textRow: PickerRow {
            height: root.rowHeight
            icon: cell.modelData.icon ?? ""
            title: cell.modelData.title
            selected: cell.index === root.selectedIndex
            hoverable: root.hoverEnabled
            onClicked: root.activated(cell.index)
        }
    }
}
