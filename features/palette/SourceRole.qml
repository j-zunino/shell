pragma Singleton

import Quickshell

// Source role values shared by the Command palette and its Sources.
Singleton {
    readonly property string none: "none"
    readonly property string exclusive: "exclusive"
    readonly property string primary: "primary"
    readonly property string fallback: "fallback"
}
