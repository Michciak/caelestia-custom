pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Scheme
import qs.components

// Tiny drawing of how a layout places its windows
Item {
    id: root

    required property var rects
    property color color: Colours.palette.onSurfaceVariant
    property real gap: 2

    clip: true

    Repeater {
        model: root.rects

        Rectangle {
            required property var modelData
            required property int index

            // The gap goes between the windows only, the outer edges stay flush
            x: Math.round(modelData[0] * (root.width + root.gap))
            y: Math.round(modelData[1] * (root.height + root.gap))
            width: Math.round((modelData[0] + modelData[2]) * (root.width + root.gap)) - root.gap - x
            height: Math.round((modelData[1] + modelData[3]) * (root.height + root.gap)) - root.gap - y
            radius: Math.min(2, width / 4, height / 4)
            color: root.color
            opacity: index === 0 ? 1 : 0.5
        }
    }

    Behavior on color {
        CAnim {}
    }
}
