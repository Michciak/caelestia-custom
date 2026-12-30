pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.components.controls

// An icon and one or two lines next to it, then whatever is put inside
RowLayout {
    id: root

    property string icon
    property string image // Instead of the icon
    required property string title
    property string subtitle
    property color subtitleColour: Colours.palette.onSurfaceVariant
    property bool live // The subtitle is a number that keeps changing, a fade each time would only blink
    property bool active
    property bool busy
    property bool opens // With an arrow, for a card that leads somewhere

    // Not a binding: a ring that runs from the start drops it, and would never stop
    onBusyChanged: ring.running = busy

    Layout.fillWidth: true
    spacing: Tokens.spacing.small

    StyledRect {
        implicitWidth: implicitHeight
        implicitHeight: 40

        radius: Tokens.rounding.full
        color: root.active ? Colours.palette.primary : Colours.layer(Colours.palette.surfaceContainerHighest, 2)

        MaterialIcon {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 1
            animate: true
            text: root.icon
            color: root.active ? Colours.palette.onPrimary : Colours.palette.onSurfaceVariant
        }

        Loader {
            anchors.centerIn: parent
            active: root.image
            sourceComponent: IconImage {
                asynchronous: true
                implicitSize: 24
                source: root.image
            }
        }

        CircularIndicator {
            id: ring

            anchors.fill: parent
            visible: animState !== CircularIndicator.Stopped // A new one is seen for a moment otherwise
            strokeWidth: 3
            bgColour: "transparent"
            running: false
        }
    }

    Item {
        Layout.fillWidth: true
        implicitWidth: Math.max(title.implicitWidth, subtitle.implicitWidth)
        implicitHeight: title.implicitHeight + Math.max(0, subtitle.room)

        StyledText {
            id: title

            anchors.left: parent.left
            anchors.right: parent.right
            animate: true
            text: root.title
            elide: Text.ElideRight
        }

        StyledText {
            id: subtitle

            // Moves the title out of the way
            property real room: root.subtitle ? implicitHeight : 0

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: title.bottom
            animate: !root.live
            text: root.subtitle
            color: root.subtitleColour
            font: Tokens.font.label.small
            elide: Text.ElideRight

            Behavior on room {
                Anim {
                    type: Anim.FastSpatial
                }
            }
        }
    }

    MaterialIcon {
        Layout.rightMargin: Tokens.padding.small
        visible: root.opens
        text: "chevron_right"
        color: Colours.palette.onSurfaceVariant
    }
}
