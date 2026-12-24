pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Text lives in memory; preview images are temporary files under cacheRoot.
Singleton {
    id: root

    property int maxTextBytes: 2 * 1024 * 1024
    property int maxTextEntries: 200
    property int maxImageBytes: 64 * 1024 * 1024
    property int maxImageEntries: 100
    property int staleTempAge: 5 * 60 * 1000
    property bool cacheReady: false

    signal changed(string namespace, string key)

    readonly property string runtimeDir: {
        const runtime = Quickshell.env("XDG_RUNTIME_DIR");
        return runtime ? String(runtime).replace(/\/+$/, "") : "";
    }
    readonly property bool imagesEnabled: root.runtimeDir !== ""
    readonly property string cacheRoot: root.runtimeDir ? root.runtimeDir + "/quickshell/cache" : ""
    readonly property string legacyCacheRoot: {
        const cacheHome = Quickshell.env("XDG_CACHE_HOME");
        const home = Quickshell.env("HOME");
        if (cacheHome)
            return String(cacheHome).replace(/\/+$/, "") + "/quickshell/cache";
        if (home)
            return String(home).replace(/\/+$/, "") + "/.cache/quickshell/cache";
        return "";
    }

    // text: { [namespace\0key]: { namespace, key, value, bytes, used } }
    property var textEntries: ({})
    property var textClaims: ({})
    property int textSequence: 0

    // images: path -> { bytes, used }; imageByBase: filename base -> path
    property var imageFiles: ({})
    property var imageByBase: ({})
    property var imageClaims: ({})
    property int imageSequence: 0

    property var iconPaths: ({})
    readonly property var iconPreference: ["/24x24/apps/", "/scalable/apps/", "/32x32/apps/", "/48x48/apps/", "/64x64/apps/", "/128x128/apps/", "/256x256/apps/", "/24x24/", "/scalable/"]

    function entryKey(namespace, key) {
        return namespace + "\u0000" + key;
    }

    function textCost(text) {
        return String(text).length * 2;
    }

    function touchText(entry) {
        entry.used = ++root.textSequence;
    }

    function getText(namespace, key) {
        const entry = root.textEntries[root.entryKey(namespace, key)];
        if (entry === undefined)
            return undefined;
        root.touchText(entry);
        return entry.value;
    }

    function putText(namespace, key, text) {
        const value = String(text);
        const id = root.entryKey(namespace, key);
        delete root.textClaims[id];

        const bytes = root.textCost(value);
        if (bytes > root.maxTextBytes || root.maxTextEntries <= 0)
            return;

        root.textEntries[id] = {
            namespace: namespace,
            key: key,
            value: value,
            bytes: bytes,
            used: ++root.textSequence
        };
        root.evictText();
        root.changed(namespace, key);
    }

    function claimText(namespace, key) {
        const id = root.entryKey(namespace, key);
        if (root.textEntries[id] !== undefined || root.textClaims[id] !== undefined)
            return false;
        root.textClaims[id] = {
            namespace: namespace
        };
        return true;
    }

    function releaseText(namespace, key) {
        delete root.textClaims[root.entryKey(namespace, key)];
    }

    function evictText() {
        const ids = Object.keys(root.textEntries);
        let totalBytes = 0;
        for (const id of ids)
            totalBytes += root.textEntries[id].bytes;

        while (ids.length > 0 && (ids.length > root.maxTextEntries || totalBytes > root.maxTextBytes)) {
            let oldest = ids[0];
            for (const id of ids) {
                if (root.textEntries[id].used < root.textEntries[oldest].used)
                    oldest = id;
            }
            totalBytes -= root.textEntries[oldest].bytes;
            delete root.textEntries[oldest];
            ids.splice(ids.indexOf(oldest), 1);
        }
    }

    function hash(value) {
        let h = 5381;
        const text = String(value);
        for (let i = 0; i < text.length; i++)
            h = ((h << 5) + h + text.charCodeAt(i)) | 0;
        return (h >>> 0).toString(16);
    }

    function namespaceDir(namespace) {
        if (!root.cacheRoot)
            return "";
        const segment = String(namespace).replace(/[^A-Za-z0-9._-]/g, "_") || "default";
        return root.cacheRoot + "/" + segment;
    }

    function imageBase(namespace, key) {
        const label = String(key).replace(/[^A-Za-z0-9._-]/g, "_").slice(0, 48) || "item";
        return label + "-" + root.hash(namespace + "\u0000" + key);
    }

    function baseFromPath(path) {
        const file = path.slice(path.lastIndexOf("/") + 1);
        const dot = file.lastIndexOf(".");
        return dot > 0 ? file.slice(0, dot) : file;
    }

    // Pure path builder. Callers create the directory, write a temp file in it and rename over
    // this path before calling commitImage.
    function imagePath(namespace, key, ext) {
        if (!root.imagesEnabled)
            return "";
        const directory = root.namespaceDir(namespace);
        const suffix = String(ext || "png").replace(/[^A-Za-z0-9]/g, "") || "png";
        return directory + "/" + root.imageBase(namespace, key) + "." + suffix;
    }

    function claimImage(namespace, key) {
        const base = root.imageBase(namespace, key);
        if (root.imageByBase[base] !== undefined || root.imageClaims[base] !== undefined)
            return false;
        root.imageClaims[base] = {
            namespace: namespace
        };
        return true;
    }

    function releaseImage(namespace, key) {
        delete root.imageClaims[root.imageBase(namespace, key)];
    }

    function commitImage(namespace, key, path, bytes) {
        const base = root.imageBase(namespace, key);
        delete root.imageClaims[base];

        const previous = root.imageByBase[base];
        if (previous && previous !== path)
            root.deleteImage(previous);

        const size = Number(bytes) || 0;
        if (size > root.maxImageBytes || root.maxImageEntries <= 0) {
            if (root.imageFiles[path])
                root.deleteImage(path);
            else
                root.deleteFile(path);
            return;
        }

        root.imageFiles[path] = {
            bytes: size,
            used: Date.now()
        };
        root.imageByBase[base] = path;
        root.evictImages();
        root.changed(namespace, key);
    }

    function imageUrl(namespace, key) {
        if (!root.imagesEnabled)
            return "";
        const path = root.imageByBase[root.imageBase(namespace, key)];
        if (!path)
            return "";
        const file = root.imageFiles[path];
        if (!file)
            return "";
        file.used = Date.now();
        // Persist access order because startup LRU seeds from file mtime.
        Quickshell.execDetached(["touch", "--", path]);
        return "file://" + path;
    }

    function deleteFile(path) {
        Quickshell.execDetached(["rm", "-f", "--", path]);
    }

    function deleteImage(path) {
        const file = root.imageFiles[path];
        if (!file)
            return;
        delete root.imageFiles[path];
        const base = root.baseFromPath(path);
        if (root.imageByBase[base] === path)
            delete root.imageByBase[base];
        root.deleteFile(path);
    }

    function evictImages() {
        const paths = Object.keys(root.imageFiles);
        let totalBytes = 0;
        for (const path of paths)
            totalBytes += root.imageFiles[path].bytes;

        while (paths.length > 0 && (paths.length > root.maxImageEntries || totalBytes > root.maxImageBytes)) {
            let oldest = "";
            for (const path of paths) {
                if (root.imageClaims[root.baseFromPath(path)] !== undefined)
                    continue;
                if (!oldest || root.imageFiles[path].used < root.imageFiles[oldest].used)
                    oldest = path;
            }
            if (!oldest)
                break;
            totalBytes -= root.imageFiles[oldest].bytes;
            root.deleteImage(oldest);
            paths.splice(paths.indexOf(oldest), 1);
        }
    }

    function loadImages(output) {
        if (!root.imagesEnabled)
            return;
        for (const line of output.split("\n")) {
            if (!line)
                continue;
            const fields = line.split("\t");
            if (fields.length < 3)
                continue;
            const path = fields[0];
            if (root.imageFiles[path] !== undefined)
                continue;
            const name = path.slice(path.lastIndexOf("/") + 1);
            if (name.startsWith("."))
                continue;
            const modified = Number(fields[2]) || 0;
            if (name.endsWith(".tmp")) {
                if (Date.now() - modified * 1000 > root.staleTempAge)
                    root.deleteFile(path);
                continue;
            }
            const bytes = Number(fields[1]) || 0;
            root.imageFiles[path] = {
                bytes: bytes,
                used: modified * 1000
            };
            root.imageByBase[root.baseFromPath(path)] = path;
        }
        root.evictImages();
    }

    function remove(namespace, key) {
        let removed = false;
        const id = root.entryKey(namespace, key);
        if (root.textEntries[id] !== undefined) {
            delete root.textEntries[id];
            removed = true;
        }
        if (root.textClaims[id] !== undefined) {
            delete root.textClaims[id];
            removed = true;
        }

        const base = root.imageBase(namespace, key);
        delete root.imageClaims[base];
        const path = root.imageByBase[base];
        if (path) {
            root.deleteImage(path);
            removed = true;
        }

        if (removed)
            root.changed(namespace, key);
    }

    function clear(namespace) {
        let removed = false;
        for (const id of Object.keys(root.textEntries)) {
            if (root.textEntries[id].namespace === namespace) {
                delete root.textEntries[id];
                removed = true;
            }
        }
        for (const id of Object.keys(root.textClaims)) {
            if (root.textClaims[id].namespace === namespace) {
                delete root.textClaims[id];
                removed = true;
            }
        }

        if (root.imagesEnabled) {
            const directory = root.namespaceDir(namespace) + "/";
            for (const path of Object.keys(root.imageFiles)) {
                if (path.startsWith(directory)) {
                    root.deleteImage(path);
                    removed = true;
                }
            }
        }
        for (const base of Object.keys(root.imageClaims)) {
            if (root.imageClaims[base].namespace === namespace) {
                delete root.imageClaims[base];
                removed = true;
            }
        }

        if (removed)
            root.changed(namespace, "");
    }

    function rankIcon(path) {
        const i = root.iconPreference.findIndex(dir => path.includes(dir));
        return i < 0 ? root.iconPreference.length : i;
    }

    function iconUrl(name) {
        if (!name)
            return "";
        const file = name.startsWith("/") ? name : root.iconPaths[name];
        return file ? "file://" + file : "";
    }

    Process {
        running: true
        command: ["sh", "-c", "IFS=:; for base in \"${XDG_DATA_HOME:-$HOME/.local/share}\" $XDG_DATA_DIRS; do d=\"$base/icons/hicolor\"; [ -d \"$d\" ] && find -L \"$d\" -type f \\( -name '*.png' -o -name '*.svg' \\) 2>/dev/null; done"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const map = {};
                for (const line of text.split("\n")) {
                    const file = line.slice(line.lastIndexOf("/") + 1);
                    const dot = file.lastIndexOf(".");
                    if (dot <= 0)
                        continue;
                    const name = file.slice(0, dot);
                    if (!map[name] || root.rankIcon(line) < root.rankIcon(map[name]))
                        map[name] = line;
                }
                root.iconPaths = map;
            }
        }
    }

    Process {
        running: true
        command: [
            "sh",
            "-c",
            'if [ -n "$1" ]; then umask 077; rm -rf -- "$1" && mkdir -p -- "$1" || exit 1; fi; if [ -n "$2" ]; then rm -rf -- "$2"; fi',
            "sh",
            root.cacheRoot,
            root.legacyCacheRoot
        ]
        onExited: root.cacheReady = true
    }

    Process {
        running: root.cacheReady && root.imagesEnabled
        command: ["sh", "-c", "d=\"$1\"; [ -d \"$d\" ] || exit 0; find \"$d\" -type f -printf '%p\\t%s\\t%T@\\n' 2>/dev/null", "sh", root.cacheRoot]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: root.loadImages(text)
        }
    }
}
