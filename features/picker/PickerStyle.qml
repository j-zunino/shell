pragma Singleton

import Quickshell
import qs.config

// Picker geometry tokens. Colors and typography stay in Theme.
Singleton {
    id: root

    readonly property int width: 800
    readonly property int listHeight: 400
    readonly property int listPadding: Theme.spacingSm
    readonly property int iconSize: Theme.iconSize
    readonly property int indicatorWidth: 100
    readonly property int indicatorDuration: 800
    readonly property real sidepanelWidth: 0.65
    readonly property real topOffset: 0.25
}
