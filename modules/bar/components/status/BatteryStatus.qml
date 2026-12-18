pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell.Services.UPower
import Caelestia.Config
import qs.components
import qs.services

Item {
    id: root

    required property color colour

    readonly property bool hasBattery: UPower.displayDevice.isLaptopBattery
    readonly property real charge: Math.max(0, Math.min(1, UPower.displayDevice.percentage))
    readonly property bool charging: !UPower.onBattery && [
        UPowerDeviceState.Charging,
        UPowerDeviceState.FullyCharged,
        UPowerDeviceState.PendingCharge
    ].includes(UPower.displayDevice.state)
    readonly property color indicatorColour: !UPower.onBattery || charge > 0.2 ? colour : Colours.palette.m3error
    readonly property real diameter: Math.min(32, Tokens.sizes.bar.innerWidth - 4)

    implicitWidth: hasBattery ? diameter : fallback.implicitWidth
    implicitHeight: hasBattery ? diameter : fallback.implicitHeight

    Item {
        id: ring

        visible: root.hasBattery
        width: root.diameter
        height: width

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 3
                strokeColor: Colours.palette.m3outlineVariant
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: ring.width / 2
                    centerY: ring.height / 2
                    radiusX: (ring.width - 3) / 2
                    radiusY: radiusX
                    startAngle: -90
                    sweepAngle: 360
                }
            }

            ShapePath {
                strokeWidth: 3
                strokeColor: root.indicatorColour
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: ring.width / 2
                    centerY: ring.height / 2
                    radiusX: (ring.width - 3) / 2
                    radiusY: radiusX
                    startAngle: -90
                    sweepAngle: root.charge * 360
                }
            }
        }

        StyledText {
            anchors.centerIn: parent
            text: Math.round(root.charge * 100)
            color: root.indicatorColour
            font: Tokens.font.label.builders.small.size(Tokens.font.label.small.pointSize - 1).weight(600).build()
        }

        // Mask the ring behind the badge so the bolt stays readable.
        Rectangle {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: 13
            height: width
            radius: width / 2
            visible: root.charging
            color: Colours.tPalette.m3surfaceContainer

            MaterialIcon {
                anchors.centerIn: parent
                text: "bolt"
                color: root.indicatorColour
                fontStyle: Tokens.font.icon.size(12).build()
                fill: 1
            }
        }
    }

    MaterialIcon {
        id: fallback

        visible: !root.hasBattery
        animate: true
        text: {
            if (PowerProfiles.profile === PowerProfile.PowerSaver)
                return "energy_savings_leaf";
            if (PowerProfiles.profile === PowerProfile.Performance)
                return "rocket_launch";
            return "balance";
        }
        color: root.colour
        fill: 1
    }
}
