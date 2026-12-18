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
    property int previewLimit: 50000 // characters sent to the sidepanel; clipboard text can be much larger
    property int decodeEpoch: 0

    onCurrentItemChanged: updatePreview()

    function previewId() {
        const item = root.currentItem;
        return item && (item.kind === "text" || item.kind === "link") ? item.id : "";
    }

    function displayPreview(text) {
        root.previewText = text.length > root.previewLimit ? text.slice(0, root.previewLimit) : text;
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
            root.displayPreview(cached);
            return;
        }

        previewText = "";
        root.ensureDecode(id);
    }

    function startDecode(id) {
        decodingId = id;
        decode.targetId = id;
        decode.epoch = decodeEpoch;
        decode.output = "";
        decode.streamDone = false;
        decode.exited = false;
        decode.exitCode = 0;
        decode.command = ["cliphist", "decode", id];
        decode.running = true;
    }

    function continuePreview(finishedId) {
        const requested = previewId();
        if (!requested || requested === finishedId)
            return;

        const cached = Cache.getText("clipboard", requested);
        if (cached !== undefined) {
            root.displayPreview(cached);
            return;
        }

        Qt.callLater(() => {
            if (!root.decodingId && previewId() === requested)
                root.ensureDecode(requested);
        });
    }

    // Waits for both the collector and the exit code so a non-zero exit cannot cache partial output.
    function completeDecode() {
        if (!root.decodingId || root.decodingId !== decode.targetId)
            return;
        if (!decode.exited || !decode.streamDone)
            return;

        if (decode.exitCode === 0)
            root.finishDecode(decode.targetId, decode.output);
        else
            root.failDecode(decode.targetId);
    }

    function finishDecode(id, text) {
        if (root.decodingId !== id)
            return;
        root.decodingId = "";

        // The history was reset while this decode was running; the id may now mean another entry.
        if (decode.epoch !== root.decodeEpoch) {
            Cache.releaseText("clipboard", id);
            root.continuePreview(id);
            return;
        }

        Cache.putText("clipboard", id, text);

        if (previewId() === id)
            root.displayPreview(text);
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

    function maxEntryId(entries) {
        let max = 0;
        for (const entry of entries) {
            const id = Number(entry.id);
            if (id > max)
                max = id;
        }
        return max;
    }

    // cliphist ids are monotonic; an empty list or a lower maximum means the history was reset.
    function historyReset(previous, next) {
        if (next.length === 0)
            return previous.length > 0;
        return previous.length > 0 && root.maxEntryId(next) < root.maxEntryId(previous);
    }

    function resetClipboardCache() {
        root.decodeEpoch++;
        Cache.clear("clipboard");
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
            onStreamFinished: {
                const next = root.parse(text);
                if (root.historyReset(root.entries, next))
                    root.resetClipboardCache();
                root.entries = next;
            }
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
        property string output: ""
        property bool streamDone: false
        property bool exited: false
        property int exitCode: 0
        property int epoch: 0

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                decode.output = text;
                decode.streamDone = true;
                root.completeDecode();
            }
        }
        onExited: (code, status) => {
            decode.exited = true;
            decode.exitCode = code;
            root.completeDecode();
        }
        onRunningChanged: {
            // A failed start never emits exited; release the claim so the preview can recover.
            if (!running && !decode.exited && !decode.streamDone)
                root.failDecode(decode.targetId);
        }
    }
}
