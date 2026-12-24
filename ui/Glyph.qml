pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.config

Item {
    id: root

    property var icon: []
    property int size: Theme.iconSize
    property color color: Theme.fg
    property real strokeWidth: 2

    implicitWidth: size
    implicitHeight: size

    function paint(value) {
        if (value === "none")
            return "transparent";
        return value === "current" ? root.color : value;
    }

    Item {
        width: Theme.iconSize
        height: Theme.iconSize
        scale: root.size / Theme.iconSize
        transformOrigin: Item.TopLeft

        Repeater {
            model: root.icon

            delegate: Shape {
                id: layer
                required property var modelData

                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: root.paint(layer.modelData.stroke ?? "current")
                    strokeWidth: layer.modelData.stroke === "none" ? -1 : root.strokeWidth
                    fillColor: root.paint(layer.modelData.fill ?? "none")
                    fillRule: ShapePath.WindingFill
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathSvg {
                        path: layer.modelData.d
                    }
                }
            }
        }
    }
}
