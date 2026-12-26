pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services

// The battery drawn as a slider: filled to the charge, with a handle at the limit to drag
RowLayout {
    id: root

    readonly property int charge: Math.round(UPower.displayDevice.percentage * 100)
    readonly property bool low: charge < 20 && !BatteryChargeLimit.charging
    // Where the handle is while dragged, otherwise at the limit that is set
    readonly property int limit: drag.pressed ? drag.value : BatteryChargeLimit.limit

    spacing: Tokens.spacing.medium

    RowLayout {
        Layout.fillWidth: true
        spacing: 3

        ClippingRectangle {
            id: battery

            Layout.fillWidth: true
            implicitHeight: 40
            radius: Tokens.rounding.full
            color: Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)

            // Past the limit, never filled
            Canvas {
                id: hatch

                readonly property color line: Colours.palette.m3outlineVariant

                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                width: parent.width * 0.2
                onLineChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    ctx.strokeStyle = line;
                    ctx.lineWidth = 2;
                    for (let x = -height; x < width; x += 9) {
                        ctx.beginPath();
                        ctx.moveTo(x, height);
                        ctx.lineTo(x + height, 0);
                        ctx.stroke();
                    }
                }
            }

            // Covers the hatching up to the handle
            Rectangle {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                width: handle.x
                color: Colours.palette.m3surfaceContainerHighest
            }

            StyledRect {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                implicitWidth: parent.width * Math.min(1, root.charge / 100)
                topRightRadius: Tokens.rounding.extraSmall
                bottomRightRadius: Tokens.rounding.extraSmall
                color: root.low ? Colours.palette.m3error : Colours.palette.m3primary

                Behavior on implicitWidth {
                    Anim {}
                }
            }

            RowLayout {
                anchors.left: parent.left
                anchors.leftMargin: Tokens.padding.large
                anchors.verticalCenter: parent.verticalCenter
                spacing: Tokens.spacing.extraSmall

                StyledText {
                    text: `${root.charge}%`
                    // Next to the fill rather than on it when there is next to none
                    color: root.charge < 20 ? Colours.palette.m3onSurface : Colours.palette.m3onPrimary
                    font: Tokens.font.body.small
                }

                MaterialIcon {
                    visible: BatteryChargeLimit.charging && !BatteryChargeLimit.limitReached
                    text: "bolt"
                    color: root.charge < 20 ? Colours.palette.m3onSurface : Colours.palette.m3onPrimary
                    fontStyle: Tokens.font.icon.small
                    fill: 1
                }
            }

            StyledRect {
                id: handle

                anchors.verticalCenter: parent.verticalCenter
                x: Math.min(parent.width - width - 4, parent.width * root.limit / 100 - width / 2)
                implicitWidth: drag.pressed ? 7 : 5
                implicitHeight: parent.height - (drag.pressed || drag.containsMouse ? 6 : 12)
                radius: Tokens.rounding.full
                color: Colours.palette.m3onSurface
                // Stands out over the fill as well
                border.width: 1
                border.color: Colours.palette.m3surfaceContainer

                Behavior on x {
                    Anim {
                        type: Anim.FastSpatial
                    }
                }

                Behavior on implicitHeight {
                    Anim {
                        type: Anim.FastSpatial
                    }
                }
            }

            // Only the end the limit can be on, so a click on the fill doesn't change it
            MouseArea {
                id: drag

                readonly property list<int> limits: BatteryChargeLimit.allowedLimits
                readonly property int value: {
                    const at = (x + mouseX) / battery.width * 100;
                    return limits.reduce((best, l) => Math.abs(l - at) < Math.abs(best - at) ? l : best, limits[0]);
                }

                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                width: parent.width * 0.26
                hoverEnabled: true
                preventStealing: true
                cursorShape: Qt.SizeHorCursor
                onReleased: {
                    if (value !== BatteryChargeLimit.limit)
                        BatteryChargeLimit.setLimit(value);
                }
            }
        }

        // The battery's terminal
        StyledRect {
            implicitWidth: 4
            implicitHeight: 14
            topRightRadius: Tokens.rounding.extraSmall
            bottomRightRadius: Tokens.rounding.extraSmall
            color: Colours.palette.m3outlineVariant
        }
    }

    // The limit
    StyledText {
        Layout.preferredWidth: widest.width
        horizontalAlignment: Text.AlignRight
        text: `${root.limit}%`
        color: Colours.palette.m3primary
        font: Tokens.font.label.large

        TextMetrics {
            id: widest

            text: "100%"
            font: Tokens.font.label.large
        }
    }
}
