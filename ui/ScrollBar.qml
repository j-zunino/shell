import QtQuick
import qs.config

Rectangle {
    id: root

    required property Flickable target

    width: 4
    radius: width / 2
    color: Theme.opacity(Theme.border, 0.5)

    height: Math.max(24, target.visibleArea.heightRatio * target.height)
    x: parent.width - width - 2
    y: Math.min(target.height - height, target.visibleArea.yPosition * target.height)

    visible: target.visibleArea.heightRatio < 0.999 && hideTimer.running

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
