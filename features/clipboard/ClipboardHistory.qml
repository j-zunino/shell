pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.features.picker

Scope {
    id: root

    property var item: null
    property int previewLimit: 50000

    property var entries: []
    property bool refreshed: false
    property bool watching: false
    property bool failed: false

    property string previewText: ""
    property string previewImageUrl: ""
    property bool previewImageLoading: false
    property string previewImageError: ""

    property int decodeEpoch: 0
    property string decodingId: ""

    readonly property string itemId: root.currentId()
    readonly property string previewKind: {
        const kind = root.currentKind();
        if (kind === "image")
            return Cache.imagesEnabled ? "image" : "";
        if (kind === "text" || kind === "link")
            return "text";
        return "";
    }
    readonly property bool loading: watcher.running || list.running

    // Read item fields through functions because sibling bindings may not have
    // updated yet while onItemChanged runs.
    function currentId() {
        return root.item?.id ?? "";
    }

    function currentKind() {
        return root.item?.kind ?? "";
    }

    function currentTitle() {
        return root.item?.title ?? "";
    }

    onItemChanged: root.queuePreview()

    function refresh() {
        if (root.loading)
            return;
        root.refreshed = true;
        watcher.running = true;
        list.output = "";
        list.streamDone = false;
        list.exited = false;
        list.exitCode = 0;
        list.running = true;
    }

    function displayPreview(text) {
        root.previewText = text.length > root.previewLimit
            ? text.slice(0, root.previewLimit)
            : text;
    }

    function imageCacheKey() {
        return root.currentId() + "\u0000" + root.currentTitle();
    }

    function textCacheKey() {
        return root.currentId() + "\u0000" + root.currentTitle();
    }

    function imageExtension(title) {
        const match = String(title).match(/\b(png|jpe?g|webp|gif|bmp|ico|tiff?|avif)\b/i);
        if (!match)
            return "";
        const ext = match[1].toLowerCase();
        return ext === "jpeg" ? "jpg" : ext;
    }

    function isTextItem() {
        return root.currentKind() === "text" || root.currentKind() === "link";
    }

    function isCurrent(id, kind, key) {
        if (root.currentId() !== id)
            return false;
        if (kind === "image")
            return root.currentKind() === "image" && root.imageCacheKey() === key;
        return root.isTextItem() && root.textCacheKey() === key;
    }

    function clearPreview() {
        root.previewText = "";
        root.previewImageUrl = "";
        root.previewImageLoading = false;
        root.previewImageError = "";
    }

    function displayImage(url) {
        root.previewImageUrl = url;
        root.previewImageLoading = false;
        root.previewImageError = "";
    }

    function showCachedPreview() {
        if (root.currentKind() === "image") {
            const cached = Cache.imageUrl("clipboard", root.imageCacheKey());
            if (!cached)
                return false;
            root.displayImage(cached);
            return true;
        }

        if (!root.isTextItem())
            return false;

        const cached = Cache.getText("clipboard", root.textCacheKey());
        if (cached === undefined)
            return false;
        root.displayPreview(cached);
        return true;
    }

    // Wait for a pause in selection changes before decoding a preview.
    function queuePreview() {
        previewTimer.stop();
        root.clearPreview();

        const id = root.currentId();
        const kind = root.currentKind();
        if (!id || (!root.isTextItem() && (kind !== "image" || !Cache.imagesEnabled)))
            return;

        if (root.showCachedPreview())
            return;

        if (kind === "image")
            root.previewImageLoading = true;
        previewTimer.restart();
    }

    function updatePreview() {
        const id = root.currentId();
        const kind = root.currentKind();
        if (!id || (!root.isTextItem() && (kind !== "image" || !Cache.imagesEnabled)))
            return;

        if (root.showCachedPreview())
            return;

        if (kind === "image") {
            root.previewImageLoading = true;
            root.ensureImageDecode(id);
            return;
        }

        root.ensureTextDecode(id);
    }

    function ensureTextDecode(id) {
        if (root.decodingId)
            return;
        const key = root.textCacheKey();
        if (!Cache.claimText("clipboard", key))
            return;
        root.startTextDecode(id, key);
    }

    function ensureImageDecode(id) {
        if (root.decodingId || !Cache.imagesEnabled)
            return;
        const key = root.imageCacheKey();
        if (Cache.claimImage("clipboard", key)) {
            root.startImageDecode(id, key);
            return;
        }

        if (root.showCachedPreview())
            return;
        if (root.isCurrent(id, "image", key))
            root.showImageError("Can't preview image");
    }

    function resetDecode(kind, id, epoch) {
        root.decodingId = id;
        decode.kind = kind;
        decode.targetId = id;
        decode.targetKey = "";
        decode.targetPath = "";
        decode.epoch = epoch;
        decode.output = "";
        decode.streamDone = false;
        decode.exited = false;
        decode.exitCode = 0;
    }

    function startTextDecode(id, key) {
        root.resetDecode("text", id, root.decodeEpoch);
        decode.targetKey = key;
        decode.command = ["cliphist", "decode", id];
        decode.running = true;
    }

    function startImageDecode(id, key) {
        const extension = root.imageExtension(root.currentTitle()) || "png";
        const path = Cache.imagePath("clipboard", key, extension);
        const temp = path + ".tmp";
        const directory = Cache.namespaceDir("clipboard");

        root.resetDecode("image", id, root.decodeEpoch);
        decode.targetKey = key;
        decode.targetPath = path;
        decode.command = [
            "sh",
            "-c",
            'umask 077; if mkdir -p "$1" && cliphist decode "$4" > "$3" && mv "$3" "$2"; then stat -c %s "$2"; else rm -f "$3"; exit 1; fi',
            "sh",
            directory,
            path,
            temp,
            id
        ];
        decode.running = true;
    }

    function continuePreview() {
        const id = root.currentId();
        if (!id || (!root.isTextItem() && (root.currentKind() !== "image" || !Cache.imagesEnabled)))
            return;

        if (root.showCachedPreview())
            return;

        Qt.callLater(() => {
            if (root.decodingId || root.currentId() !== id)
                return;
            if (root.currentKind() === "image")
                root.ensureImageDecode(id);
            else if (root.isTextItem())
                root.ensureTextDecode(id);
        });
    }

    // Waits for both the collector and exit code so a non-zero exit cannot cache
    // partial output.
    function completeDecode() {
        if (!root.decodingId || root.decodingId !== decode.targetId)
            return;
        if (!decode.exited || !decode.streamDone)
            return;

        if (decode.exitCode !== 0) {
            root.failDecode(decode.targetId);
            return;
        }

        if (decode.kind === "image")
            root.finishImageDecode(decode.targetId);
        else
            root.finishDecode(decode.targetId, decode.output);
    }

    function finishDecode(id, text) {
        if (root.decodingId !== id)
            return;
        const key = decode.targetKey;
        root.decodingId = "";

        // The history was reset while this decode was running; the id may now mean another entry.
        if (decode.epoch !== root.decodeEpoch) {
            Cache.releaseText("clipboard", key);
            root.continuePreview();
            return;
        }

        const preview = text.slice(0, root.previewLimit);
        Cache.putText("clipboard", key, preview);

        if (root.isCurrent(id, "text", key))
            root.displayPreview(preview);
        else
            root.continuePreview();
    }

    function finishImageDecode(id) {
        if (root.decodingId !== id)
            return;

        const key = decode.targetKey;
        const path = decode.targetPath;
        const bytes = Number(decode.output.trim());
        root.decodingId = "";

        if (decode.epoch !== root.decodeEpoch) {
            Cache.releaseImage("clipboard", key);
            Cache.deleteFile(path);
            root.continuePreview();
            return;
        }

        if (!Number.isFinite(bytes) || bytes <= 0) {
            root.rejectImageDecode(id, key, path, "Can't preview image");
            return;
        }

        if (bytes > Cache.maxImageBytes) {
            root.rejectImageDecode(id, key, path, "Image too large to preview");
            return;
        }

        Cache.commitImage("clipboard", key, path, bytes);
        const url = Cache.imageUrl("clipboard", key);
        if (!url) {
            root.rejectImageDecode(id, key, path, "Can't preview image");
            return;
        }

        if (root.isCurrent(id, "image", key))
            root.displayImage(url);
        else
            root.continuePreview();
    }

    function rejectImageDecode(id, key, path, message) {
        Cache.releaseImage("clipboard", key);
        Cache.deleteFile(path);
        if (root.isCurrent(id, "image", key))
            root.showImageError(message);
        else
            root.continuePreview();
    }

    function showImageError(message) {
        root.previewImageUrl = "";
        root.previewImageLoading = false;
        root.previewImageError = message;
    }

    function failDecode(id) {
        if (root.decodingId !== id)
            return;

        const kind = decode.kind;
        const key = decode.targetKey;
        const path = decode.targetPath;
        const stale = decode.epoch !== root.decodeEpoch;
        root.decodingId = "";

        if (kind === "image") {
            if (!stale) {
                root.rejectImageDecode(id, key, path, "Can't preview image");
                return;
            }
            Cache.releaseImage("clipboard", key);
            Cache.deleteFile(path);
            root.continuePreview();
            return;
        }

        Cache.releaseText("clipboard", key);
        if (!stale && root.isCurrent(id, "text", key)) {
            root.previewText = "";
            return;
        }
        root.continuePreview();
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
                type = root.imageExtension(title) ? "image" : "binary";
            else if (/^(https?:\/\/|file:\/\/|www\.)/i.test(title))
                type = "link";

            parsed.push({
                id: id,
                title: title,
                kind: type,
                key: Matcher.normalize(title),
                glyph: Icons[type] ?? []
            });
        }
        return parsed;
    }

    function completeList() {
        if (!list.exited || !list.streamDone)
            return;

        root.failed = list.exitCode !== 0;
        if (root.failed) {
            root.entries = [];
            return;
        }

        const next = root.parse(list.output);
        if (root.historyReset(root.entries, next))
            root.resetClipboardCache();
        root.entries = next;
    }

    Process {
        id: watcher
        command: ["pgrep", "-x", "wl-paste"]
        onExited: code => root.watching = code === 0
    }

    Process {
        id: list
        command: ["cliphist", "list"]
        property string output: ""
        property bool streamDone: false
        property bool exited: false
        property int exitCode: 0
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                list.output = text;
                list.streamDone = true;
                root.completeList();
            }
        }
        onExited: code => {
            list.exited = true;
            list.exitCode = code;
            root.completeList();
        }
    }

    Timer {
        id: previewTimer
        interval: 100
        onTriggered: root.updatePreview()
    }

    Process {
        id: decode
        property string kind: ""
        property string targetId: ""
        property string targetKey: ""
        property string targetPath: ""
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
        onExited: code => {
            decode.exited = true;
            decode.exitCode = code;
            root.completeDecode();
        }
        onRunningChanged: {
            // A failed start never emits exited; release the claim so the preview
            // can recover.
            if (!running && !decode.exited && !decode.streamDone)
                root.failDecode(decode.targetId);
        }
    }
}
