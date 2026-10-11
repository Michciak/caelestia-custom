pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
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

    // When plugged in and not at limit: scale relative to charging limit
    // When at limit or unplugged: show actual level
    readonly property real effectivePercentage: {
        if (!isLaptopBattery) return UPower.displayDevice.percentage;
        if (BatteryChargeLimit.ready) {
            const limit = BatteryChargeLimit.limit / 100.0;
            const actual = UPower.displayDevice.percentage;
            if (actual >= limit) return 1.0;
            return actual / limit;
        }
        return UPower.displayDevice.percentage;
    }

    Connections {
        target: BatteryChargeLimit
        function onLimitChanged(): void {
            // Trigger re-evaluation of effectivePercentage
            root.effectivePercentage
        }
    }

    implicitWidth: layout.implicitWidth
    implicitHeight: layout.implicitHeight

    ColumnLayout {
        id: layout
        anchors.centerIn: parent
        spacing: 0

        // Battery icon
        MaterialIcon {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true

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
                return Icons.getBatteryIcon(effectivePercentage, isCharging);
            }

            color: !UPower.onBattery || effectivePercentage > 0.2 ? root.colour : Colours.palette.m3error
        }

        // Percentage text
        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: isLaptopBattery ? String(Math.round(UPower.displayDevice.percentage * 100)) + "%" : ""
            color: !UPower.onBattery || effectivePercentage > 0.2 ? root.colour : Colours.palette.m3error
            font: Tokens.font.icon.small
        }
    }
}
