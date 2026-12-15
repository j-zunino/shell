pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.ui

Popup {
    id: root

    property list<Provider> providers: []
    property alias text: input.text
    property alias input: input

    readonly property Provider provider: {
        const on = Array.from(root.providers).filter(p => p.enabled);
        return on.find(p => p.prefix && root.text.startsWith(p.prefix)) ?? on.find(p => !p.prefix) ?? null;
    }
    readonly property string term: root.text.slice(root.provider?.prefix.length ?? 0).trim()
    readonly property var results: root.provider?.results ?? []
    readonly property bool hasItems: root.results.length > 0
    readonly property bool listVisible: root.hasItems || root.term !== ""
    readonly property var current: root.results[view.currentIndex] ?? null // -1 on an empty list

    readonly property int rowHeight: 48 // TODO: shouldn't be hard-coded, other items might be bigger
    readonly property int maxListHeight: 480
    readonly property int listHeight: root.hasItems ? Math.min(root.results.length * root.rowHeight, root.maxListHeight) : 140

    padding: Theme.spacingLg / 2
    topPadding: Theme.spacingLg
    spacing: Theme.spacingMd

    implicitWidth: 600

    signal dismissed

    function accept(item) {
        if (!item)
            return;
        root.provider?.activated(item);
        root.dismissed();
    }

    // Rows only highlight on hover once the pointer has actually moved, so a window
    // reopened under a stationary cursor does not highlight the row beneath it.
    property bool hoverEnabled: true
    property point _hoverAnchor: Qt.point(0, 0)
    property bool _hoverAnchored: false

    function resetHover() {
        root.hoverEnabled = false;
        root._hoverAnchored = false;
    }

    function move(delta) {
        if (view.count)
            view.currentIndex = (view.currentIndex + delta + view.count) % view.count;
    }

    function reset() {
        text = "";
        view.currentIndex = 0;
        root.resetHover();
    }

    function handle(name) {
        switch (name) {
        case "next":
            root.move(1);
            break;
        case "prev":
            root.move(-1);
            break;
        case "accept":
            root.accept(root.current);
            break;
        }
    }

    // A new term starts again from the top result.
    onTermChanged: {
        view.currentIndex = 0;
        root.resetHover();
    }

    Binding {
        target: root.provider
        property: "query"
        value: root.term
    }

    Input {
        id: input
        Layout.fillWidth: true
        Layout.preferredHeight: contentHeight
        Layout.leftMargin: Theme.pad
        Layout.rightMargin: Theme.pad
        placeholder: root.provider?.placeholder ?? ""
        keyScope: "picker"
        onAction: name => root.handle(name)
    }

    Separator {
        Layout.fillWidth: true
        Layout.leftMargin: Theme.pad
        Layout.rightMargin: Theme.pad
        visible: root.listVisible
    }

    ListView {
        id: view
        Layout.fillWidth: true
        Layout.preferredHeight: root.listHeight
        visible: root.hasItems
        clip: true
        reuseItems: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.results

        // Keep the cursor inside a list that just shrank.
        onCountChanged: view.currentIndex = Math.min(Math.max(view.currentIndex, 0), view.count - 1)
        onCurrentIndexChanged: {
            if (view.currentIndex >= 0)
                view.positionViewAtIndex(view.currentIndex, ListView.Contain);
        }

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

        delegate: PickerItem {
            required property var modelData

            width: ListView.view.width
            height: root.rowHeight
            icon: modelData.icon ?? ""
            title: modelData.title
            selected: ListView.isCurrentItem
            hoverable: root.hoverEnabled
            onClicked: root.accept(modelData)
        }
    }

    EmptyState {
        Layout.fillWidth: true
        Layout.preferredHeight: root.listHeight
        visible: root.listVisible && !root.hasItems
        title: "No results"
        description: "No matches for “" + root.term + "”"
    }
}
