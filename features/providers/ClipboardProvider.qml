pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.features.clipboard
import qs.features.picker

Provider {
    id: root

    property int limit: 50
    readonly property var entries: history.entries.map(entry => ({
        id: entry.id,
        title: entry.title,
        kind: entry.kind,
        key: Matcher.normalize(entry.title),
        glyph: Icons[entry.kind] ?? []
    }))

    prefix: "!"
    icon: Icons.clip
    placeholder: "Search clipboard…"
    sidepanel: {
        if (history.previewKind === "image")
            return imagePreview;
        if (history.previewKind === "text")
            return textPreview;
        return null;
    }

    loading: history.loading
    results: {
        if (!history.watching)
            return [];
        return Matcher.filter(root.entries, root.query, root.limit);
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

    onSelected: history.refresh()
    onActivated: item => Clipboard.copyEntry(item?.id)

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
