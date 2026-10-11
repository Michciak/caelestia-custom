pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Singleton {
    id: root

    signal limitChanged()

    readonly property list<int> allowedLimits: [80, 85, 90, 95, 100]

    property int limit: 80 {
        notify: limitChanged
    }
    property bool ready: false

    readonly property bool batteryAvailable: UPower.displayDevice.isLaptopBattery
    readonly property bool pluggedIn: batteryAvailable && !UPower.onBattery

    readonly property bool charging: pluggedIn
        && [
            UPowerDeviceState.Charging,
            UPowerDeviceState.PendingCharge
        ].includes(UPower.displayDevice.state)

    readonly property bool limitReached:
        batteryAvailable
        && pluggedIn
        && UPower.displayDevice.percentage * 100 >= root.limit - 0.25
        && (
            !charging
            || UPower.displayDevice.changeRate <= 1.0
        )

    function refresh(): void {
        limitFile.reload();
    }

    function setLimit(value: int): void {
        if (!allowedLimits.includes(value))
            return;

        if (setter.running)
            return;

        setter.command = [
            "sudo",
            "-n",
            "/usr/local/sbin/caelestia-battery-limit",
            "set",
            String(value)
        ];

        setter.running = true;
    }

    FileView {
        id: limitFile

        path: "/sys/class/power_supply/BAT0/charge_control_end_threshold"
        printErrors: false
        watchChanges: true

        onLoaded: {
            const value = Number(limitFile.text().trim());

            if (root.allowedLimits.includes(value)) {
                root.limit = value;
                root.ready = true;
            }
        }

        onTextChanged: {
            const value = Number(limitFile.text().trim());

            if (root.allowedLimits.includes(value)) {
                root.limit = value;
                root.ready = true;
            }
        }

        onFileChanged: reload()
    }

    Process {
        id: setter

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0)
                root.refresh();
        }
    }

    Component.onCompleted: refresh()
}
