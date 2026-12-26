pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.features.picker
import qs.services

Source {
    id: root

    limit: 50
    loading: history.loading
    items: history.entries.map(entry => ({
        id: entry.id,
        title: entry.title,
        kind: entry.kind,
        glyph: Icons[entry.kind] ?? [],
        preview: root.previewFor(entry.kind),
        actions: [{
            id: "copy",
            label: "Copy",
            run: ctx => {
                ctx.close();
                Clipboard.copyEntry(entry.id);
            }
        }]
    }))
    emptyMessage: {
        if (!history.refreshed || history.loading)
            return "";
        if (!history.watching)
            return "wl-paste --watch is not running";
        if (history.failed)
            return "cliphist failed to list history";
        return history.entries.length ? "" : "Clipboard history is empty";
    }

    function previewFor(kind) {
        if (kind === "image")
            return Cache.imagesEnabled ? imagePreview : null;
        if (kind === "text" || kind === "link")
            return textPreview;
        return null;
    }

    function activate() {
        history.refresh();
    }

    ClipboardHistory {
        id: history

        item: root.currentItem
    }

    Connections {
        target: ClipboardWipe

        function onWiped() {
            history.clear();
        }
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
