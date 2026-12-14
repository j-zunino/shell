import QtQuick
import QtQuick.Layouts
import qs.config
import qs.features.picker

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
    readonly property string placeholder: root.provider?.placeholder ?? ""
    readonly property var results: root.provider?.results ?? []

    property int index: 0
    readonly property var current: root.results[root.index] ?? null
    readonly property bool hasBody: root.results.length > 0 || root.term !== ""

    padding: Theme.spacingLg / 2
    topPadding: Theme.spacingLg
    spacing: Theme.spacingMd

    signal dismissed

    function accept(item) {
        if (!item)
            return;
        const source = root.provider;
        root.dismissed();
        source?.activated(item);
    }

    Connections {
        target: input
        function onActiveFocusChanged() {
            if (input.activeFocus)
                list.resetHover();
        }
    }

    Binding {
        target: root.provider
        property: "query"
        value: root.term
    }

    function handle(name) {
        const n = root.results.length;
        switch (name) {
        case "next":
            if (n)
                index = (index + 1) % n;
            break;
        case "prev":
            if (n)
                index = (index - 1 + n) % n;
            break;
        case "accept":
            accept(current);
            break;
        case "close":
            dismissed();
            break;
        }
    }

    // typing resets to the top result
    onTextChanged: {
        index = 0;
        list.resetHover();
    }
    onResultsChanged: if (index >= root.results.length)
        index = Math.max(0, root.results.length - 1)

    implicitWidth: 600

    Input {
        id: input
        Layout.fillWidth: true
        Layout.preferredHeight: contentHeight
        Layout.leftMargin: Theme.pad
        Layout.rightMargin: Theme.pad
        placeholder: root.placeholder
        keyScope: "picker"
        onAction: name => root.handle(name)
    }

    PickerList {
        id: list
        Layout.fillWidth: true

        visible: root.hasBody
        model: root.results
        selectedIndex: root.index
        term: root.term
        onActivated: i => root.accept(root.results[i])
    }
}
