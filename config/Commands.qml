pragma Singleton
import Quickshell

// Session commands shown by the picker's ":" mode.
Singleton {
    readonly property var items: [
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
}
