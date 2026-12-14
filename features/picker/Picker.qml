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

    padding: Theme.spacingLg / 2
    topPadding: Theme.spacingLg
    spacing: Theme.spacingMd

    signal dismissed

    function accept(item) {
        if (!item)
            return;
        root.provider?.activated(item);
        root.dismissed();
    }

    function reset() {
        text = "";
        list.reset();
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
        switch (name) {
        case "next":
            list.move(1);
            break;
        case "prev":
            list.move(-1);
            break;
        case "accept":
            accept(list.current);
            break;
        case "close":
            dismissed();
            break;
        }
    }

    implicitWidth: 600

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

    PickerList {
        id: list
        Layout.fillWidth: true

        visible: root.results.length > 0 || root.term !== ""
        model: root.results
        term: root.term
        onActivated: item => root.accept(item)
    }
}
