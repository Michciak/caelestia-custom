pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.services
import qs.modules.bar.popouts.cards

// The battery, what the laptop draws and the power modes, in cards like the ones of the utilities panel
CardColumn {
    id: root

    required property PopoutState popouts

    readonly property bool hasBattery: UPower.displayDevice.isLaptopBattery
    // UPower reports a battery held at the limit as "pending charge", so only the plain charging state means that
    // power is really going into it
    readonly property bool charging: !UPower.onBattery && !BatteryChargeLimit.limitReached && UPower.displayDevice.state === UPowerDeviceState.Charging
    // In seconds, 0 if unknown
    readonly property real chargeTime: {
        const device = UPower.displayDevice;
        const missing = device.energyCapacity * BatteryChargeLimit.limit / 100 - device.energy;
        return device.changeRate > 0 && missing > 0 ? missing / device.changeRate * 3600 : 0;
    }

    // The card of the modes tells about the one the pointer is over
    readonly property var shownMode: PowerModes.modes[modes.hovered >= 0 ? modes.hovered : PowerModes.mode]

    function formatSeconds(seconds: real): string {
        const total = Math.max(0, Math.round(seconds));
        const hours = Math.floor(total / 3600);
        const minutes = Math.floor((total % 3600) / 60);
        return hours > 0 ? `${hours}h ${minutes}m` : `${minutes}m`;
    }

    Process {
        running: true
        command: ["sh", "-c", 'for h in /sys/class/hwmon/hwmon*; do [ "$(cat "$h/name")" = amdgpu ] && echo "$h/power1_input" && break; done']
        stdout: StdioCollector {
            onStreamFinished: chipPower.path = text.trim()
        }
    }

    // What the chip itself draws, all there is to show while plugged in but not charging
    FileView {
        id: chipPower

        readonly property real watts: Number(text()) / 1000000 || 0

        printErrors: false
    }

    // There are no change events for it
    Timer {
        running: !UPower.onBattery && !root.charging
        repeat: true
        interval: 2000
        onTriggered: chipPower.reload()
    }

    Card {
        shown: root.hasBattery

        ChargeLimit {
            label: {
                if (BatteryChargeLimit.limitReached)
                    return Tr.tr("Limit reached");
                if (UPower.onBattery)
                    return Tr.tr("Battery");
                return root.charging ? Tr.tr("Charging") : Tr.tr("Not charging");
            }
        }
    }

    CardPair {
        shown: root.hasBattery

        Card {
            // A third, or what it takes
            property real share: Math.max(root.width / 3, draw.implicitWidth + Tokens.padding.large * 2)

            Layout.fillWidth: false
            Layout.preferredWidth: share

            Behavior on share {
                Anim {}
            }

            CardHead {
                id: draw

                icon: root.charging ? "bolt" : UPower.onBattery ? "monitoring" : "memory"
                title: root.charging ? Tr.tr("Power") : UPower.onBattery ? Tr.tr("Usage") : Tr.tr("CPU + GPU")
                subtitle: {
                    const watts = root.charging || UPower.onBattery ? Math.abs(UPower.displayDevice.changeRate) : chipPower.watts;
                    return watts > 0 ? `${watts.toFixed(1)} W` : "—";
                }
                live: true
            }
        }

        Card {
            CardHead {
                icon: root.charging || UPower.onBattery ? "schedule" : "power"
                title: root.charging ? Tr.tr("Time left") : UPower.onBattery ? Tr.tr("Time remaining") : Tr.tr("Status")
                subtitle: {
                    if (!root.charging && !UPower.onBattery)
                        return Tr.tr("Plugged");
                    const seconds = root.charging ? root.chargeTime : UPower.displayDevice.timeToEmpty;
                    return seconds > 0 ? root.formatSeconds(seconds) : "...";
                }
            }
        }
    }

    Card {
        shown: PowerProfiles.degradationReason !== PerformanceDegradationReason.None
        color: Colours.palette.errorContainer

        CardHead {
            icon: "warning"
            // TRANSLATORS: charger or thermal warning: the battery cannot draw full power
            title: Tr.tr("Performance degraded")
            subtitle: {
                switch (PowerProfiles.degradationReason) {
                case PerformanceDegradationReason.HighTemperature:
                    return Tr.tr("The device is too hot");
                case PerformanceDegradationReason.LapDetected:
                    return Tr.tr("The device is on a lap");
                default:
                    return Tr.tr("Unknown reason");
                }
            }
        }
    }

    Card {
        CardHead {
            icon: root.shownMode.icon
            title: root.shownMode.name
            subtitle: root.shownMode.description
        }

        CardChoice {
            id: modes

            choices: PowerModes.modes
            current: PowerModes.mode
            onPicked: index => PowerModes.setMode(index)
        }
    }

    Card {
        clickable: true
        onClicked: {
            root.popouts.hasCurrent = false;
            Calendar.openDashboard("performance");
        }

        CardHead {
            icon: "speed"
            title: Tr.tr("Open performance")
            opens: true
        }
    }
}
