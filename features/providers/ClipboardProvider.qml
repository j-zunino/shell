pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.features.picker

Provider {
    id: root

    prefix: "!"
    icon: Icons.clip
    loading: watcher.running || list.running
    results: root.watching ? Matcher.filter(root.entries, root.query, root.limit) : []

    sidepanel: Component {
        TextPreview {
            text: root.previewText
            itemId: root.currentItem?.id ?? ""

            anchors.fill: parent
        }
    }

    emptyMessage: {
        if (!root.refreshed || root.loading)
            return "";
        if (!root.watching)
            return "wl-paste --watch is not running";
        if (root.failed)
            return "cliphist failed to list history";
        return root.entries.length ? "" : "Clipboard history is empty";
    }

    property int limit: 50              // displayed results only; search covers all history
    property var entries: []
    property bool refreshed: false
    property bool watching: false
    property bool failed: false

    property string previewText: ""
    property string decodingId: ""

    onCurrentItemChanged: updatePreview()

    function previewId() {
        const item = root.currentItem;
        return item && (item.kind === "text" || item.kind === "link") ? item.id : "";
    }

    function ensureDecode(id) {
        if (root.decodingId || !Cache.claimText("clipboard", id))
            return;
        startDecode(id);
    }

    function updatePreview() {
        const id = previewId();
        if (!id) {
            previewText = "";
            return;
        }

        const cached = Cache.getText("clipboard", id);
        if (cached !== undefined) {
            previewText = cached;
            return;
        }

        previewText = "";
        root.ensureDecode(id);
    }

    function startDecode(id) {
        decodingId = id;
        decode.targetId = id;
        decode.command = ["cliphist", "decode", id];
        decode.running = true;
    }

    function continuePreview(finishedId) {
        const requested = previewId();
        if (!requested || requested === finishedId)
            return;

        const cached = Cache.getText("clipboard", requested);
        if (cached !== undefined) {
            previewText = cached;
            return;
        }

        Qt.callLater(() => {
            if (!root.decodingId && previewId() === requested)
                root.ensureDecode(requested);
        });
    }

    function finishDecode(id, text) {
        if (root.decodingId !== id)
            return;
        root.decodingId = "";
        Cache.putText("clipboard", id, text);

        if (previewId() === id)
            previewText = text;
        else
            root.continuePreview(id);
    }

    function failDecode(id) {
        if (root.decodingId !== id)
            return;
        root.decodingId = "";
        Cache.releaseText("clipboard", id);
        root.continuePreview(id);
    }

    function parse(output) {
        const parsed = [];
        for (const line of output.split("\n")) {
            const fields = line.split("\t");
            if (fields.length < 2)
                continue;

            const id = fields[0];
            const title = fields.slice(1).join("\t").trim();
            if (!/^\d+$/.test(id) || !title)
                continue;

            let type = "text";
            if (/^\[\[ binary data /i.test(title))
                type = "image";
            else if (/^(https?:\/\/|file:\/\/|www\.)/i.test(title))
                type = "link";

            parsed.push({
                id: id,
                title: title,
                kind: type,
                key: Matcher.normalize(title),
                glyph: Icons[type]
            });
        }
        return parsed;
    }

    function refresh() {
        if (root.loading)
            return;
        root.refreshed = true;
        watcher.running = true;
        list.running = true;
    }

    onSelected: refresh()

    onActivated: item => {
        if (!item?.id)
            return;
        Quickshell.execDetached(["sh", "-c", "cliphist decode \"$1\" | wl-copy", "sh", item.id]);
    }

    Process {
        id: watcher
        command: ["pgrep", "-x", "wl-paste"]
        onExited: code => root.watching = code === 0
    }

    Process {
        id: list
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: root.entries = root.parse(text)
        }
        onExited: code => {
            root.failed = code !== 0;
            if (root.failed)
                root.entries = [];
        }
    }

    Process {
        id: decode
        property string targetId: ""
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: root.finishDecode(decode.targetId, text)
        }
        onExited: code => {
            if (code !== 0)
                root.failDecode(decode.targetId);
        }
    }
}
