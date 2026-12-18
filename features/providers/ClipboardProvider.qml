pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import qs.config
import qs.features.picker

Provider {
    id: root

    prefix: "!"
    icon: Icons.clip
    // placeholder: "Search clipboard…"
    loading: watcherProcess.running || listProcess.running

    property int limit: 50
    property var entries: []
    property var parsedEntries: []
    property bool watcherRunning: false
    property bool watcherChecked: false
    property bool listLoaded: false
    property bool listFailed: false

    function parse(output) {
        const parsed = [];
        for (const line of output.split("\n")) {
            if (parsed.length >= root.limit)
                break;
            const fields = line.split("\t");
            if (fields.length < 2)
                continue;

            // Newer cliphist emits id, mime, format, preview; 0.7.0 emits id, preview.
            const withFields = fields.length >= 4;
            const id = fields[0];
            const mime = withFields ? fields[1] : "";
            const format = withFields ? fields[2] : "";
            const title = (withFields ? fields.slice(3) : fields.slice(1)).join("\t").trim();
            if (!/^\d+$/.test(id) || !title)
                continue;

            let type = "text";
            if (format || /^\[\[ binary data /i.test(title))
                type = "image";
            else if (mime.includes("text/uri-list") || /^(https?:\/\/|file:\/\/|www\.)/i.test(title))
                type = "link";

            parsed.push({
                id: id,
                title: title,
                key: Matcher.normalize(title),
                type: type,
                glyph: Icons[type] ?? []
            });
        }
        return parsed;
    }

    function refresh() {
        if (watcherProcess.running || listProcess.running)
            return;
        root.watcherChecked = false;
        root.listLoaded = false;
        root.listFailed = false;
        root.parsedEntries = [];
        watcherProcess.running = true;
        listProcess.running = true;
    }

    function settle() {
        if (!root.watcherChecked || !root.listLoaded)
            return;
        if (!root.watcherRunning) {
            root.entries = [];
            root.emptyMessage = "wl-paste --watch is not running";
            return;
        }
        if (root.listFailed || !root.parsedEntries.length) {
            root.entries = [];
            root.emptyMessage = "Clipboard history is empty";
            return;
        }
        root.entries = root.parsedEntries;
        root.emptyMessage = "";
    }

    Process {
        id: watcherProcess
        command: ["sh", "-c", "pgrep -x wl-paste >/dev/null"]

        onExited: code => {
            root.watcherRunning = code === 0;
            root.watcherChecked = true;
            root.settle();
        }
    }

    Process {
        id: listProcess
        command: ["sh", "-c", "cliphist list -fields id,mime,format,preview"]

        stdout: StdioCollector {
            id: output

            onStreamFinished: {
                root.parsedEntries = root.parse(output.text);
                root.listLoaded = true;
                root.settle();
            }
        }

        onExited: code => {
            if (code === 0 || root.listLoaded)
                return;
            root.listFailed = true;
            root.listLoaded = true;
            root.settle();
        }
    }

    results: Matcher.filter(root.entries, root.query, root.limit)

    onActivated: item => {
        if (!item?.id)
            return;
        Quickshell.execDetached(["sh", "-c", "cliphist decode \"$1\" | wl-copy", "sh", item.id]);
    }
}
