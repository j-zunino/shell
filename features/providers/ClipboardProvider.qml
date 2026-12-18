pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.features.clipboard
import qs.features.picker

Provider {
    id: root

    prefix: "!"
    icon: Icons.clip
    loading: history.loading
    results: history.watching ? Matcher.filter(history.entries, root.query, root.limit) : []

    sidepanel: Component {
        TextPreview {
            text: history.previewText
            itemId: history.itemId

            anchors.fill: parent
        }
    }

    emptyMessage: {
        if (!history.refreshed || history.loading)
            return "";
        if (!history.watching)
            return "wl-paste --watch is not running";
        if (history.failed)
            return "cliphist failed to list history";
        return history.entries.length ? "" : "Clipboard history is empty";
    }

    property int limit: 50 // displayed results only; search covers all history

    readonly property string previewId: {
        const item = root.currentItem;
        return item && (item.kind === "text" || item.kind === "link") ? item.id : "";
    }

    onSelected: history.refresh()
    onActivated: item => history.copy(item?.id)

    ClipboardHistory {
        id: history

        itemId: root.previewId
    }
}
