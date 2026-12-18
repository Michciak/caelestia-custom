import QtQuick
import Quickshell
import Quickshell.Services.UPower
import Caelestia
import Caelestia.Config
import Caelestia.Services
import qs.services

Scope {
    id: root

    readonly property list<var> warnLevels:
        GlobalConfig.general.battery.warnLevels
            .slice()
            .sort((a, b) => a.level - b.level)

    property real lastPercentage: 100
    property bool wasCharging: false
    property bool chargeLimitToastShown: false

    function handleBatteryWarnings(): void {
        const p = UPower.displayDevice.percentage * 100;

        if (!UPower.onBattery) {
            root.lastPercentage = p;
            return;
        }

        if (root.lastPercentage >= 0) {
            for (const level of root.warnLevels) {
                if (p <= level.level && root.lastPercentage > level.level) {
                    Toaster.toast(
                        level.title ?? qsTr("Battery warning"),
                        level.message ?? qsTr("Battery level is low"),
                        level.icon ?? "battery_android_alert",
                        level.critical ? Toast.Error : Toast.Warning
                    );
                    break;
                }
            }
        }

        if (!hibernateTimer.running
                && p <= GlobalConfig.general.battery.criticalLevel) {
            Toaster.toast(
                qsTr("Hibernating in 5 seconds"),
                qsTr("Hibernating to prevent data loss"),
                "battery_android_alert",
                Toast.Error
            );
            hibernateTimer.start();
        }

        root.lastPercentage = p;
    }

    function handleChargeLimit(): void {
        if (!BatteryChargeLimit.batteryAvailable)
            return;

        if (UPower.onBattery) {
            root.wasCharging = false;
            root.chargeLimitToastShown = false;
            return;
        }

        if (BatteryChargeLimit.charging) {
            root.wasCharging = true;

            if (!BatteryChargeLimit.limitReached)
                root.chargeLimitToastShown = false;

            return;
        }

        if (!root.wasCharging || root.chargeLimitToastShown)
            return;

        if (BatteryChargeLimit.limitReached) {
            Toaster.toast(
                qsTr("Charge limit reached"),
                qsTr("Battery stopped charging at %1%")
                    .arg(BatteryChargeLimit.limit),
                "power"
            );

            root.chargeLimitToastShown = true;
        }
    }

    Connections {
        target: UPower

        function onOnBatteryChanged(): void {
            if (!UPower.displayDevice.ready)
                return;

            root.wasCharging = false;
            root.chargeLimitToastShown = false;

            if (UPower.onBattery) {
                if (GlobalConfig.utilities.toasts.chargingChanged) {
                    Toaster.toast(
                        qsTr("Charger unplugged"),
                        qsTr("Battery is discharging"),
                        "power_off"
                    );
                }

                root.handleBatteryWarnings();
            } else {
                if (GlobalConfig.utilities.toasts.chargingChanged) {
                    Toaster.toast(
                        qsTr("Charger plugged in"),
                        qsTr("Battery is charging"),
                        "power"
                    );
                }

                root.lastPercentage = 100;
                root.handleChargeLimit();
            }
        }
    }

    Connections {
        target: UPower.displayDevice

        function onReadyChanged(): void {
            if (!UPower.displayDevice.ready)
                return;

            root.handleBatteryWarnings();
            root.handleChargeLimit();
        }

        function onPercentageChanged(): void {
            if (!UPower.displayDevice.ready)
                return;

            root.handleBatteryWarnings();
            root.handleChargeLimit();
        }

        function onStateChanged(): void {
            if (!UPower.displayDevice.ready)
                return;

            root.handleChargeLimit();
        }

        function onChangeRateChanged(): void {
            if (!UPower.displayDevice.ready)
                return;

            root.handleChargeLimit();
        }
    }

    Connections {
        target: BatteryChargeLimit

        function onLimitChanged(): void {
            root.chargeLimitToastShown = false;
            root.handleChargeLimit();
        }

        function onLimitReachedChanged(): void {
            root.handleChargeLimit();
        }

        function onChargingChanged(): void {
            root.handleChargeLimit();
        }
    }

    Timer {
        id: hibernateTimer

        interval: 5000
        onTriggered: SessionManager.hibernate()
    }
}
