pragma ComponentBehavior: Bound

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

    function parse(output) {
        const parsed = [];
        for (const line of output.split("\n")) {
            const fields = line.split("\t");
            // Newer cliphist emits id, mime, format, preview; 0.7 only emits id, preview.
            if (fields.length < 2)
                continue;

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

    onActiveChanged: if (active)
        refresh()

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
        command: ["cliphist", "list", "-fields", "id,mime,format,preview"]
        stdout: StdioCollector {
            onStreamFinished: root.entries = root.parse(text)
        }
        onExited: code => {
            root.failed = code !== 0;
            if (root.failed)
                root.entries = [];
        }
    }
}
