import QtQuick
import qs.config

Rectangle {
    id: root

    property bool vertical: false
    property int thickness: Theme.borderWidth

    color: Theme.opacity(Theme.border, Theme.borderOpacity)

    implicitWidth: vertical ? thickness : 0
    implicitHeight: vertical ? 0 : thickness
}
