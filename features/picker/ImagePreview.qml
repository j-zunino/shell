import QtQuick
import qs.config

Item {
    id: root

    property string source: ""
    property bool loading: false
    property string error: ""
    property int padding: Theme.spacingMd

    readonly property int fitWidth: Math.max(1, Math.round(width - padding * 2))
    readonly property int fitHeight: Math.max(1, Math.round(height - padding * 2))
    readonly property bool imageLoading: {
        return root.source !== "" && image.status === Image.Loading;
    }
    readonly property string message: {
        if (root.error)
            return root.error;
        if (root.loading || root.imageLoading)
            return "Loading image…";
        if (image.status === Image.Error)
            return "Can't preview image";
        return "";
    }

    Image {
        id: image

        source: root.source
        fillMode: Image.PreserveAspectFit
        visible: status === Image.Ready
        sourceSize: Qt.size(root.fitWidth, root.fitHeight)
        x: root.padding
        y: root.padding
        width: root.fitWidth
        height: root.fitHeight
        asynchronous: true
        cache: false
    }

    Text {
        text: root.message
        visible: root.message !== "" && image.status !== Image.Ready
        color: Theme.muted
        font.pixelSize: Theme.fontSizeSm
        font.family: Theme.font
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        width: Math.min(implicitWidth, Math.max(1, root.width - root.padding * 2))
        anchors.centerIn: parent
    }
}
