pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.ui

Surface {
    id: root

    property alias text: input.text
    property alias input: input

    property bool hoverEnabled: false
    property var hoverAnchor: null

    readonly property int rowHeight: 48 // TODO: shouldn't be hard-coded, other items might be bigger
    readonly property int visibleRows: 8 // the list scrolls past this many rows
    readonly property int listPadding: Theme.spacingSm
    readonly property int listHeight: root.hasItems ? Math.min(root.results.length, root.visibleRows) * root.rowHeight + root.listPadding * 2 : 140

    readonly property string term: root.text.slice(root.provider?.prefix.length ?? 0).trim()
    readonly property var results: root.provider?.results ?? []
    readonly property bool hasItems: root.results.length > 0
    readonly property var current: root.results[view.currentIndex] ?? null // -1 on an empty list

    property list<Provider> providers: []
    // Rebuild the enabled set only when providers change, not on every keystroke.
    readonly property var enabledProviders: Array.from(root.providers).filter(p => p.enabled)
    readonly property Provider provider: root.enabledProviders.find(p => p.prefix && root.text.startsWith(p.prefix)) ?? root.enabledProviders.find(p => !p.prefix) ?? null

    signal dismissed

    function accept(item) {
        if (!item)
            return;
        const provider = root.provider; // dismissal resets text, which can flip the active provider
        root.dismissed();
        provider?.activated(item);
    }

    function move(delta) {
        if (view.count)
            view.currentIndex = (view.currentIndex + delta + view.count) % view.count;
    }

    function reset() {
        text = "";
        view.currentIndex = 0;
        view.contentY = -root.listPadding; // the resting position; 0 would eat the top margin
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

    padding: 0
    spacing: 0

    implicitWidth: 600

    onTermChanged: {
        view.currentIndex = 0;
        view.contentY = -root.listPadding;
    }

    Binding {
        target: root.provider
        property: "query"
        value: root.term
    }

    RowLayout {
        Layout.margins: Theme.spacingLg

        Input {
            id: input
            placeholder: root.provider?.placeholder ?? ""
            keyScope: "picker"

            Layout.fillWidth: true
            Layout.preferredHeight: contentHeight

            onAction: name => root.handle(name)
        }

        Glyph {
            icon: Icons.search
            color: Theme.border
        }
    }

    Separator {
        visible: root.hasItems || root.term !== ""
        Layout.fillWidth: true
    }

    ListView {
        id: view

        Layout.fillWidth: true
        Layout.preferredHeight: root.listHeight
        topMargin: root.listPadding
        bottomMargin: root.listPadding

        clip: true
        reuseItems: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.results
        visible: root.hasItems

        // Keep the cursor inside a list that just shrank.
        onCountChanged: view.currentIndex = Math.min(Math.max(view.currentIndex, 0), view.count - 1)
        onCurrentIndexChanged: {
            if (view.currentIndex < 0)
                return;

            // positionViewAtIndex ignores the margins
            const top = view.originY + view.currentIndex * root.rowHeight;
            const lowest = top + root.rowHeight + root.listPadding - view.height;
            const highest = top - root.listPadding;
            view.contentY = Math.max(lowest, Math.min(view.contentY, highest));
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

                anchors.fill: parent
                anchors.leftMargin: root.listPadding
                anchors.rightMargin: root.listPadding

                onClicked: root.accept(row.modelData)
            }
        }

        // TODO: Dragging, hover, show only when needed, clips at the bottom
        Rectangle {
            width: 4
            radius: width / 2
            color: Theme.opacity(Theme.border, 0.5)
            visible: view.visibleArea.heightRatio < 0.999
            x: view.width - width - 2
            y: Math.min(view.height - height, view.visibleArea.yPosition * view.height)
            height: Math.max(24, view.visibleArea.heightRatio * view.height)
        }
    }

    EmptyState {
        title: "No results"
        description: "No matches for “" + root.term + "”"

        Layout.fillWidth: true
        Layout.preferredHeight: root.listHeight
        visible: root.term !== "" && !root.hasItems
    }
}
