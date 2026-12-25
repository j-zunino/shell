pragma Singleton

import QtQuick
import Quickshell

Singleton {
    readonly property color base00: "#151515"
    readonly property color base01: "#202020"
    readonly property color base02: "#303030"
    readonly property color base03: "#505050"
    readonly property color base04: "#B0B0B0"
    readonly property color base05: "#D0D0D0"
    readonly property color base06: "#E0E0E0"
    readonly property color base07: "#F5F5F5"
    readonly property color base08: "#d36a6b"
    readonly property color base09: "#dc8e5d"
    readonly property color base0A: "#d8a96c"
    readonly property color base0B: "#9cb56d"
    readonly property color base0C: "#86c1b9"
    readonly property color base0D: "#6ea5af"
    readonly property color base0E: "#c78dae"
    readonly property color base0F: "#a16946"

    readonly property color accent: base0B
    readonly property color border: base03

    readonly property color bg: base00
    readonly property color fg: base06
    readonly property color muted: base04
    readonly property color selectedFill: base01

    readonly property int radius: 12
    readonly property int borderWidth: 1
    readonly property real borderOpacity: 0.5
    readonly property real selectionOpacity: 0.2

    readonly property int iconSize: 24

    readonly property int spacingXs: 4
    readonly property int spacingSm: 8
    readonly property int spacingMd: 12
    readonly property int spacingLg: 16
    readonly property int spacingXl: 24
    readonly property int spacing2Xl: 32
    readonly property int spacing3Xl: 48
    readonly property int spacing4Xl: 64

    readonly property string font: "Inter"
    readonly property string fontMath: "New Computer Modern Math"

    readonly property int fontSizeBase: 14
    readonly property int fontSizeXs: Math.round(fontSizeBase * 0.75)   // 11
    readonly property int fontSizeSm: Math.round(fontSizeBase * 0.875)  // 12
    readonly property int fontSizeLg: Math.round(fontSizeBase * 1.125)  // 16
    readonly property int fontSizeXl: Math.round(fontSizeBase * 1.25)   // 18
    readonly property int fontSize2xl: Math.round(fontSizeBase * 1.5)   // 21
    readonly property int fontSize3xl: Math.round(fontSizeBase * 1.875) // 26
    readonly property int fontSize4xl: Math.round(fontSizeBase * 2.25)  // 32

    function opacity(base, alpha) {
        return Qt.rgba(base.r, base.g, base.b, base.a * alpha);
    }

    function mix(from, to, amount) {
        const t = Math.max(0, Math.min(1, amount));
        return Qt.rgba(from.r + (to.r - from.r) * t, from.g + (to.g - from.g) * t, from.b + (to.b - from.b) * t, from.a + (to.a - from.a) * t);
    }

    function cornerRadius(options = {}) {
        const {
            item,
            inner,
            margin = 0,
            minInner = Math.round(radius / 2)
        } = options;

        if (inner !== undefined)
            return inner > 0 ? inner + margin : 0;

        let outer = options.outer ?? item?.radius ?? radius;
        if (item && item.width > 0 && item.height > 0)
            outer = Math.min(outer, item.width / 2, item.height / 2);

        return Math.max(Math.min(minInner, outer), outer - margin);
    }
}
