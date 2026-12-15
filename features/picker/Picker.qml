pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.config
import qs.ui

Surface {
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
    readonly property var current: root.results[view.currentIndex] ?? null // -1 on an empty list

    readonly property int rowHeight: 48 // TODO: shouldn't be hard-coded, other items might be bigger
    readonly property int visibleRows: 8 // the list scrolls past this many rows
    readonly property int listPadding: Theme.spacingSm
    readonly property int listHeight: root.hasItems ? Math.min(root.results.length, root.visibleRows) * root.rowHeight + root.listPadding * 2 : 140

    padding: 0
    spacing: 0

    implicitWidth: 600

    signal dismissed

    function accept(item) {
        if (!item)
            return;
        const provider = root.provider; // dismissal resets text, which can flip the active provider
        root.dismissed();
        provider?.activated(item);
    }

    property bool hoverEnabled: false
    property var hoverAnchor: null

    function move(delta) {
        if (view.count)
            view.currentIndex = (view.currentIndex + delta + view.count) % view.count;
    }

    function reset() {
        text = "";
        view.currentIndex = 0;
        root.hoverEnabled = false;
        root.hoverAnchor = null;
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

    onTermChanged: view.currentIndex = 0

    Binding {
        target: root.provider
        property: "query"
        value: root.term
    }

    Input {
        id: input
        Layout.fillWidth: true
        Layout.preferredHeight: contentHeight
        Layout.margins: Theme.spacingLg

        placeholder: root.provider?.placeholder ?? ""
        keyScope: "picker"
        onAction: name => root.handle(name)
    }

    Separator {
        Layout.fillWidth: true
        visible: root.hasItems || root.term !== ""
    }

    ListView {
        id: view
        visible: root.hasItems

        Layout.fillWidth: true
        Layout.preferredHeight: root.listHeight
        topMargin: root.listPadding
        bottomMargin: root.listPadding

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

                if (root.hoverAnchor === null) {
                    root.hoverAnchor = point.position;
                    return;
                }

                if (point.position !== root.hoverAnchor) {
                    root.hoverAnchor = null;
                    root.hoverEnabled = true;
                }
            }
        }

        delegate: Item {
            id: row
            required property var modelData

            width: ListView.view.width
            height: root.rowHeight

            PickerItem {
                icon: row.modelData.icon ?? ""
                title: row.modelData.title

                selected: row.ListView.isCurrentItem
                hoverable: root.hoverEnabled
                onClicked: root.accept(row.modelData)

                anchors.fill: parent
                anchors.leftMargin: root.listPadding
                anchors.rightMargin: root.listPadding
            }
        }

        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
        }
    }

    EmptyState {
        title: "No results"
        description: "No matches for “" + root.term + "”"
        visible: root.term !== "" && !root.hasItems

        Layout.fillWidth: true
        Layout.preferredHeight: root.listHeight
    }
}
