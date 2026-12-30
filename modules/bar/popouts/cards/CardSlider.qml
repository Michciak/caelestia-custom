pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.Scheme
import qs.components

// A value to drag, written on the pill it fills
ClippingRectangle {
    id: root

    required property string label
    property string text: `${Math.round(value * 100)}%`
    property real value
    property real from
    property real to: 1
    property real step: 0.01
    property real normal: NaN // The value with a dot on it, to find the way back to
    readonly property alias dragging: drag.pressed

    readonly property real position: Math.max(0, Math.min(1, (value - from) / (to - from)))
    readonly property real normalPosition: (normal - from) / (to - from)

    // While dragged, and with the wheel
    signal moved(value: real)

    function move(to: real): void {
        const next = Math.max(root.from, Math.min(root.to, Number((Math.round(to / step) * step).toFixed(3))));
        if (Math.abs(next - value) > step / 2)
            moved(next);
    }

    implicitHeight: 40
    radius: Tokens.rounding.full
    color: Colours.layer(Colours.palette.surfaceContainerHighest, 2)
    opacity: enabled ? 1 : 0.5

    Face {
        color: Colours.palette.onSurface
    }

    StyledRect {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        implicitWidth: root.width * root.position
        topRightRadius: Tokens.rounding.extraSmall
        bottomRightRadius: Tokens.rounding.extraSmall
        color: drag.containsMouse || drag.pressed ? Qt.lighter(Colours.palette.primary, 1.06) : Colours.palette.primary
        clip: true

        Face {
            color: Colours.palette.onPrimary
        }

        // Follows the pointer closely while dragged
        Behavior on implicitWidth {
            Anim {
                type: root.dragging ? Anim.FastEffects : Anim.DefaultSpatial
            }
        }
    }

    MouseArea {
        id: drag

        property real scrolled

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.SizeHorCursor
        onPressed: event => root.move(root.from + event.x / width * (root.to - root.from))
        onPositionChanged: event => {
            if (pressed)
                root.move(root.from + event.x / width * (root.to - root.from));
        }
        onWheel: event => {
            // A touchpad sends small parts of a step
            scrolled += event.angleDelta.y;
            const steps = Math.trunc(scrolled / 120);
            scrolled -= steps * 120;
            if (steps !== 0)
                root.move(root.value + steps * Math.max(root.step, (root.to - root.from) / 20));
        }
    }

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    component Face: Item {
        id: face

        required property color color

        width: root.width
        height: root.height

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: Tokens.padding.large
            text: root.label
            color: face.color
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: Tokens.padding.large
            text: root.text
            color: face.color
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: !isNaN(root.normal)
            x: parent.width * (visible ? root.normalPosition : 0) - width / 2
            width: 4
            height: 4
            radius: 2
            color: face.color
            opacity: 0.5
        }
    }
}
