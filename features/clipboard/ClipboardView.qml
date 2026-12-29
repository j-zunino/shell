pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.features.palette
import qs.services

Source {
    id: root

    property int limit: 50
    readonly property var sourceItems: history.entries.map(entry => ({
            id: entry.id,
            title: entry.title,
            kind: entry.kind,
            key: Matcher.normalize(entry.title),
            glyph: Icons[entry.kind] ?? []
        }))

    items: {
        if (!history.watching)
            return [];
        return Matcher.filter(root.sourceItems, root.query, root.limit);
    }
    placeholder: "Search clipboard…"
    icon: Icons.clip
    sidepanel: {
        if (history.previewKind === "image")
            return imagePreview;
        if (history.previewKind === "text")
            return textPreview;
        return null;
    }
    loading: history.loading
    statusMessage: {
        if (!history.refreshed || history.loading)
            return "";
        if (!history.watching)
            return "wl-paste --watch is not running";
        if (history.failed)
            return "cliphist failed to list history";
        return history.entries.length ? "" : "Clipboard history is empty";
    }

    onEntered: history.refresh()

    function activate(item) {
        Clipboard.copyEntry(item?.id);
        return null;
    }

    ClipboardHistory {
        id: history

        item: root.currentItem
    }

    Component {
        id: textPreview

        TextPreview {
            text: history.previewText
            itemId: history.itemId
            anchors.fill: parent
        }
    }

    Component {
        id: imagePreview

        ImagePreview {
            source: history.previewImageUrl
            loading: history.previewImageLoading
            error: history.previewImageError
            anchors.fill: parent
        }
    }
}
