import QtQuick
import qs.config

Rectangle {
    id: root

    required property Flickable target

    width: 4
    radius: width / 2
    color: Theme.opacity(Theme.border, Theme.borderOpacity)

    readonly property real contentRatio: target.contentHeight > 0 ? Math.min(1, target.height / target.contentHeight) : 1

    height: Math.max(24, contentRatio * target.height)
    x: parent.width - width - 2
    y: Math.min(target.height - height, target.visibleArea.yPosition * target.height)

    visible: contentRatio < 0.999 && hideTimer.running

    Connections {
        target: root.target
        function onContentYChanged() {
            hideTimer.restart();
        }
    }

    Timer {
        id: hideTimer
        interval: 800
    }
}
