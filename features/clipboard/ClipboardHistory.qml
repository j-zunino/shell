pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.features.picker

Scope {
    id: root

    property var entries: []
    property bool refreshed: false
    property bool watching: false
    property bool failed: false

    property string itemId: ""
    property string previewText: ""
    property int previewLimit: 50000

    property string decodingId: ""
    property int decodeEpoch: 0

    readonly property bool loading: watcher.running || list.running

    onItemIdChanged: root.updatePreview()

    function refresh() {
        if (root.loading)
            return;
        root.refreshed = true;
        watcher.running = true;
        list.running = true;
    }

    function copy(id) {
        if (!id)
            return;
        Quickshell.execDetached(["sh", "-c", "cliphist decode \"$1\" | wl-copy", "sh", id]);
    }

    function displayPreview(text) {
        root.previewText = text.length > root.previewLimit ? text.slice(0, root.previewLimit) : text;
    }

    function ensureDecode(id) {
        if (root.decodingId || !Cache.claimText("clipboard", id))
            return;
        root.startDecode(id);
    }

    function updatePreview() {
        const id = root.itemId;
        if (!id) {
            root.previewText = "";
            return;
        }

        const cached = Cache.getText("clipboard", id);
        if (cached !== undefined) {
            root.displayPreview(cached);
            return;
        }

        root.previewText = "";
        root.ensureDecode(id);
    }

    function startDecode(id) {
        root.decodingId = id;
        decode.targetId = id;
        decode.epoch = root.decodeEpoch;
        decode.output = "";
        decode.streamDone = false;
        decode.exited = false;
        decode.exitCode = 0;
        decode.command = ["cliphist", "decode", id];
        decode.running = true;
    }

    function continuePreview(finishedId) {
        const requested = root.itemId;
        if (!requested || requested === finishedId)
            return;

        const cached = Cache.getText("clipboard", requested);
        if (cached !== undefined) {
            root.displayPreview(cached);
            return;
        }

        Qt.callLater(() => {
            if (!root.decodingId && root.itemId === requested)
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

        if (root.itemId === id)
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
