import QtQuick
import qs.config

Rectangle {
    id: root

    property bool vertical: false
    property int thickness: 1

    color: Theme.opacity(Theme.border, 0.5)

    implicitWidth: vertical ? thickness : 0
    implicitHeight: vertical ? 0 : thickness
}
