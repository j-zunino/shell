pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.ui

Item {
    id: root

    property var model: []
    property int rowHeight: 48 // TODO: shouldn't be hard-coded, other items might be bigger
    property int selectedIndex: 0
    property bool hoverEnabled: true
    property string term: ""
    property int maxListHeight: 480
    property int emptyHeight: 140

    property point _hoverAnchor: Qt.point(0, 0)
    property bool _hoverAnchored: false

    signal activated(var item)

    readonly property int count: Array.isArray(root.model) ? root.model.length : root.model?.count ?? 0
    readonly property bool hasItems: root.count > 0
    readonly property var current: root.count > 0 ? root.model[root.selectedIndex] : null
    readonly property int bodyHeight: root.hasItems ? Theme.spacingMd + Math.max(root.rowHeight, Math.min(root.count * root.rowHeight, root.maxListHeight)) : root.emptyHeight

    implicitHeight: root.bodyHeight

    // Suppress hover until the pointer actually moves. Whatever motion event first
    // arrives after a reset only sets the anchor, so a window reopened under a
    // stationary cursor does not highlight the row underneath it.
    function resetHover() {
        root.hoverEnabled = false;
        root._hoverAnchored = false;
    }

    function move(delta) {
        if (root.count)
            root.selectedIndex = (root.selectedIndex + delta + root.count) % root.count;
    }

    function reset() {
        root.selectedIndex = 0;
        root.resetHover();
    }

    // typing resets to the top result
    onTermChanged: root.reset()

    onModelChanged: {
        root.resetHover();
        root.selectedIndex = Math.min(root.selectedIndex, Math.max(0, root.count - 1));
    }

    Separator {
        anchors.left: view.left
        anchors.right: view.right
        anchors.leftMargin: Theme.pad
        anchors.rightMargin: Theme.pad
        z: 1
    }

    ListView {
        id: view
        topMargin: Theme.spacingMd

        anchors.fill: parent
        visible: root.hasItems
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        reuseItems: true
        highlightMoveDuration: 0
        model: root.model
        currentIndex: root.selectedIndex
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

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

            property Component textRow: PickerItem {
                height: root.rowHeight
                icon: cell.modelData.icon ?? ""
                title: cell.modelData.title
                selected: cell.index === root.selectedIndex
                hoverable: root.hoverEnabled
                onClicked: root.activated(cell.modelData)
            }
        }
    }

    EmptyState {
        visible: !root.hasItems && root.term.trim() !== ""
        anchors.fill: parent
        title: "No results"
        description: "No matches for “" + root.term.trim() + "”"
    }
}
