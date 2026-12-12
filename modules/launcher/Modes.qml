pragma Singleton
import Quickshell
import qs.services

Singleton {
    readonly property var prefixes: ({
            "!": "clip",
            ">": "run",
            ":": "list"
        // "=": "math"   // reserved
        })
    readonly property string placeholder: "Search… (! clipboard · > run · : commands)"
    readonly property int limit: 50

    function modeOf(q) {
        return prefixes[q.charAt(0)] ?? "apps";
    }
    function termOf(q) {
        return modeOf(q) === "apps" ? q : q.slice(1).trim();
    }

    // side effect on mode change
    function enter(mode) {
        if (mode === "clip")
            Clipboard.reload();
    }
    function isLoading(q) {
        return modeOf(q) === "clip" && Clipboard.loading;
    }

    // ---- cached sources: rebuilt only when their data changes ----
    readonly property var appItems: Array.from(DesktopEntries.applications.values).filter(e => !e.noDisplay).sort((a, b) => a.name.localeCompare(b.name)).map(e => ({
                id: "app:" + e.id,
                icon: e.icon,
                title: e.name,
                subtitle: e.comment ?? "",
                key: (e.name + " " + (e.comment ?? "")).toLowerCase(),
                run: () => e.execute()
            }))

    readonly property var clipItems: Clipboard.entries.map(c => {
        const flat = c.text.replace(/\s+/g, " ").trim().slice(0, 200);
        return {
            id: "clip:" + c.id,
            icon: "edit-paste",
            title: flat,
            key: flat.toLowerCase(),
            run: () => Clipboard.copy(c.id)
        };
    })

    readonly property var commandItems: [
        {
            id: "cmd:lock",
            icon: "system-lock-screen",
            title: "Lock",
            cmd: ["loginctl", "lock-session"]
        },
        {
            id: "cmd:suspend",
            icon: "system-suspend",
            title: "Suspend",
            cmd: ["systemctl", "suspend"]
        },
        {
            id: "cmd:reboot",
            icon: "system-reboot",
            title: "Reboot",
            cmd: ["systemctl", "reboot"]
        },
        {
            id: "cmd:poweroff",
            icon: "system-shutdown",
            title: "Power off",
            cmd: ["systemctl", "poweroff"]
        }
    ].map(c => ({
                id: c.id,
                icon: c.icon,
                title: c.title,
                subtitle: "Session",
                key: c.title.toLowerCase(),
                run: () => Quickshell.execDetached(c.cmd)
            }))

    function resolve(q) {
        const t = termOf(q);
        switch (modeOf(q)) {
        case "clip":
            return Matcher.filter(clipItems, t, limit);
        case "list":
            return Matcher.filter(commandItems, t, limit);
        case "run":
            return t ? [
                {
                    id: "run",
                    icon: "utilities-terminal",
                    title: t,
                    subtitle: "Run in shell",
                    run: () => Quickshell.execDetached(["sh", "-c", t])
                }
            ] : [];
        default:
            return Matcher.filter(appItems, t, limit);
        }
    }
}
