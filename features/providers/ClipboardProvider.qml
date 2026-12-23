pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.features.clipboard
import qs.features.picker

Provider {
    id: root

    property int limit: 50

    prefix: "!"
    icon: Icons.clip
    placeholder: "Search clipboard…"
    sidepanel: root.previewItem ? previewPanel : null

    readonly property var previewItem: {
        const item = root.currentItem;
        if (!item)
            return null;
        if (item.kind === "text" || item.kind === "link" || item.kind === "image")
            return item;
        return null;
    }

    loading: history.loading
    results: {
        if (!history.watching)
            return [];
        return Matcher.filter(history.entries, root.query, root.limit);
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

        item: root.previewItem
    }

    Component {
        id: previewPanel

        Loader {
            anchors.fill: parent
            sourceComponent: {
                if (history.previewKind === "image")
                    return imagePreview;
                if (history.previewKind === "text")
                    return textPreview;
                return null;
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
    }
}
