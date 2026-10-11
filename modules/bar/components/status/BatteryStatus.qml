pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs.components
import qs.services
import qs.utils
import Caelestia.Services

Item {
    id: root

    required property color colour

    readonly property bool isLaptopBattery: UPower.displayDevice.isLaptopBattery
    readonly property bool isCharging: [UPowerDeviceState.Charging, UPowerDeviceState.PendingCharge].includes(UPower.displayDevice.state)
    readonly property bool limitReached: BatteryChargeLimit.limitReached && BatteryChargeLimit.batteryAvailable && !UPower.onBattery

    implicitWidth: layout.implicitWidth
    implicitHeight: layout.implicitHeight

    ColumnLayout {
        id: layout
        anchors.centerIn: parent
        spacing: 0

        // Battery icon
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: batteryIcon.implicitWidth
            implicitHeight: batteryIcon.implicitHeight

            MaterialIcon {
                id: batteryIcon

                anchors.centerIn: parent
                animate: true
                fill: 1

                text: {
                    if (!isLaptopBattery) {
                        if (PowerProfiles.profile === PowerProfile.PowerSaver)
                            return "energy_savings_leaf";
                        if (PowerProfiles.profile === PowerProfile.Performance)
                            return "rocket_launch";
                        return "balance";
                    }
                    return Icons.getBatteryIcon(UPower.displayDevice.percentage, isCharging);
                }

                color: !UPower.onBattery || UPower.displayDevice.percentage > 0.2 ? root.colour : Colours.palette.m3error
            }

            // Bolt overlay when charging
            MaterialIcon {
                anchors.centerIn: parent
                visible: isCharging && isLaptopBattery
                text: "bolt"
                color: Colours.palette.primary
                fill: 0.45
            }

            // Lock icon overlay when charge limit is reached
            MaterialIcon {
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                visible: limitReached
                text: "lock_clock"
                color: Colours.palette.tertiary
                fill: 0.4
            }
        }

        // Percentage text
        StyledText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Tokens.spacing.extraSmall
            text: isLaptopBattery ? Math.round(UPower.displayDevice.percentage * 100) + "%" : ""
            color: !UPower.onBattery || UPower.displayDevice.percentage > 0.2 ? root.colour : Colours.palette.m3error
            font: Tokens.font.icon.small
        }
    }
}
