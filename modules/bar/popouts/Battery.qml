pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services

Column {
    id: root

    required property PopoutState popouts

    function powerProfileToString(p: int): string {
        switch (p) {
        case PowerProfile.Balanced:
            return Tr.trCtx("Balanced", "power profile");
        case PowerProfile.Performance:
            return Tr.trCtx("Performance", "power profile");
        case PowerProfile.PowerSaver:
            return Tr.trCtx("Power saver", "power profile");
        default:
            return Tr.trCtx("Unknown", "power profile");
        }
    }

    function perfDegradationToString(p: int): string {
        switch (p) {
        case PerformanceDegradationReason.HighTemperature:
            return Tr.tr("The device is too hot");
        case PerformanceDegradationReason.LapDetected:
            return Tr.tr("The device is on a lap");
        default:
            return Tr.tr("Unknown reason");
        }
    }

    spacing: Tokens.spacing.medium
    width: Tokens.sizes.bar.batteryWidth

    property string amdgpuPowerPath: ""

    function formatSeconds(seconds: real): string {
        const total = Math.max(0, Math.round(seconds));
        const hours = Math.floor(total / 3600);
        const minutes = Math.floor((total % 3600) / 60);

        if (hours > 0)
            return `${hours}h ${minutes}m`;

        return `${minutes}m`;
    }

    function chargeTimeToLimit(): real {
        const device = UPower.displayDevice;

        if (!device.isLaptopBattery || UPower.onBattery)
            return 0;

        if (BatteryChargeLimit.limitReached)
            return 0;

        const rate = device.changeRate;

        if (rate <= 0 || device.energyCapacity <= 0)
            return 0;

        const targetEnergy =
            device.energyCapacity * BatteryChargeLimit.limit / 100;

        if (targetEnergy <= device.energy)
            return 0;

        return (targetEnergy - device.energy) / rate * 3600;
    }

    Process {
        id: findAmdgpuPower

        command: [
            "sh",
            "-c",
            "for h in /sys/class/hwmon/hwmon*; do " +
            "if [ \"$(cat \"$h/name\" 2>/dev/null)\" = \"amdgpu\" ] && " +
            "[ -f \"$h/power1_input\" ]; then " +
            "printf '%s\\n' \"$h/power1_input\"; exit 0; fi; " +
            "done"
        ]

        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                root.amdgpuPowerPath = this.text.trim();
                amdgpuPower.reload();
            }
        }
    }

    FileView {
        id: amdgpuPower

        path: root.amdgpuPowerPath
        watchChanges: true
        printErrors: false
    }

    readonly property real amdgpuPowerWatts: {
        const value = Number(amdgpuPower.text().trim());

        if (!Number.isFinite(value) || value < 0)
            return 0;

        return value / 1000000;
    }

    RowLayout {
        width: parent.width
        spacing: Tokens.spacing.small

        StyledText {
            Layout.fillWidth: true

            text: {
                if (!UPower.displayDevice.isLaptopBattery)
                    return qsTr("Power profile: %1")
                        .arg(root.powerProfileToString(PowerProfiles.profile));

                if (BatteryChargeLimit.limitReached)
                    return qsTr("Limit reached");

                return UPower.onBattery
                    ? qsTr("Battery")
                    : qsTr("Charging");
            }

            color: BatteryChargeLimit.limitReached
                ? Colours.palette.m3primary
                : Colours.palette.m3onSurface

            elide: Text.ElideRight
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: Tokens.spacing.extraSmall

            StyledText {
                text: UPower.displayDevice.isLaptopBattery
                    ? `${Math.round(UPower.displayDevice.percentage * 100)}%`
                    : ""

                color: Colours.palette.m3onSurface
            }

            StyledText {
                visible: UPower.displayDevice.isLaptopBattery
                text: `(${BatteryChargeLimit.limit}%)`
                color: Colours.palette.m3primary
            }
        }
    }

    RowLayout {
        width: parent.width
        spacing: Tokens.spacing.small

        StyledText {
            text: qsTr("Power")
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.small
        }

        Item {
            Layout.fillWidth: true
        }

        StyledText {
            Layout.alignment: Qt.AlignRight

            text: {
                if (!UPower.displayDevice.isLaptopBattery)
                    return "";

                if (BatteryChargeLimit.limitReached) {
                    if (root.amdgpuPowerWatts > 0)
                        return `⚡︎ ${root.amdgpuPowerWatts.toFixed(1)} W`;

                    return "⚡︎ —";
                }

                return `⚡︎ ${Math.abs(
                    UPower.displayDevice.changeRate
                ).toFixed(1)} W`;
            }

            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.small
            animate: true
        }
    }

    RowLayout {
        width: parent.width
        spacing: Tokens.spacing.small

        StyledText {
            Layout.fillWidth: true

            text: BatteryChargeLimit.limitReached
                ? qsTr("Status")
                : qsTr("Time remaining")

            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.small
        }

        Item {
            Layout.fillWidth: true
        }

        StyledText {
            Layout.alignment: Qt.AlignRight

            text: {
                if (!UPower.displayDevice.isLaptopBattery)
                    return "";

                if (BatteryChargeLimit.limitReached)
                    return qsTr("Plugged");

                if (!UPower.onBattery) {
                    const seconds = root.chargeTimeToLimit();

                    return seconds > 0
                        ? root.formatSeconds(seconds)
                        : "...";
                }

                const seconds = UPower.displayDevice.timeToEmpty;

                return seconds > 0
                    ? root.formatSeconds(seconds)
                    : "...";
            }

            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.small
            animate: true
        }
    }

    Loader {
        asynchronous: true
        anchors.horizontalCenter: parent.horizontalCenter

        active: PowerProfiles.degradationReason !== PerformanceDegradationReason.None
        height: active ? ((item as Item)?.implicitHeight ?? 0) : 0

        sourceComponent: StyledRect {
            implicitWidth: child.implicitWidth + Tokens.padding.medium * 2
            implicitHeight: child.implicitHeight + Tokens.padding.large

            color: Colours.palette.m3error
            radius: Tokens.rounding.large

            Column {
                id: child

                anchors.centerIn: parent

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Tokens.spacing.small

                    MaterialIcon {
                        text: "warning"
                        color: Colours.palette.m3onError
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        // TRANSLATORS: charger or thermal warning: the battery cannot draw full power
                        text: Tr.tr("Performance degraded")
                        color: Colours.palette.m3onError
                        font: Tokens.font.title.small
                    }

                    MaterialIcon {
                        text: "warning"
                        color: Colours.palette.m3onError
                    }
                }

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter

                    text: root.perfDegradationToString(PowerProfiles.degradationReason)
                    color: Colours.palette.m3onError
                }
            }
        }
    }

    StyledRect {
        id: profiles

        property string current:
            PowerProfiles.profile === PowerProfile.PowerSaver
                ? saver.icon
                : PowerProfiles.profile === PowerProfile.Performance
                    ? perf.icon
                    : balance.icon

        anchors.horizontalCenter: parent.horizontalCenter

        implicitWidth:
            saver.implicitHeight +
            balance.implicitHeight +
            perf.implicitHeight +
            Tokens.padding.medium * 2 +
            Tokens.spacing.largeIncreased * 2

        implicitHeight:
            Math.max(
                saver.implicitHeight,
                balance.implicitHeight,
                perf.implicitHeight
            ) + Tokens.padding.small

        color: Colours.tPalette.m3surfaceContainer
        radius: Tokens.rounding.full

        StyledRect {
            id: indicator

            color: Colours.palette.m3primary
            radius: Tokens.rounding.full
            state: profiles.current

            states: [
                State {
                    name: saver.icon

                    Fill {
                        item: saver
                    }
                },
                State {
                    name: balance.icon

                    Fill {
                        item: balance
                    }
                },
                State {
                    name: perf.icon

                    Fill {
                        item: perf
                    }
                }
            ]

            transitions: Transition {
                AnchorAnim {}
            }
        }

        Profile {
            id: saver

            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: Tokens.padding.extraSmall

            profile: PowerProfile.PowerSaver
            icon: "energy_savings_leaf"
        }

        Profile {
            id: balance

            anchors.centerIn: parent

            profile: PowerProfile.Balanced
            icon: "balance"
        }

        Profile {
            id: perf

            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: Tokens.padding.extraSmall

            profile: PowerProfile.Performance
            icon: "rocket_launch"
        }
    }

    IconTextButton {
        width: parent.width
        inactiveColour: Colours.palette.m3primaryContainer
        inactiveOnColour: Colours.palette.m3onPrimaryContainer
        verticalPadding: Tokens.padding.extraSmall
        text: Tr.tr("Open performance")
        icon: "speed"

        onClicked: {
            root.popouts.hasCurrent = false;
            Calendar.openDashboard("performance");
        }
    }

    component Fill: AnchorChanges {
        required property Item item

        target: indicator
        anchors.left: item.left
        anchors.right: item.right
        anchors.top: item.top
        anchors.bottom: item.bottom
    }

    component Profile: Item {
        required property string icon
        required property int profile

        implicitWidth: icon.implicitHeight + Tokens.padding.small
        implicitHeight: icon.implicitHeight + Tokens.padding.small

        StateLayer {
            radius: Tokens.rounding.full

            color: profiles.current === parent.icon
                ? Colours.palette.m3onPrimary
                : Colours.palette.m3onSurface

            onClicked: PowerProfiles.profile = parent.profile
        }

        MaterialIcon {
            id: icon

            anchors.centerIn: parent

            text: parent.icon
            fontStyle: Tokens.font.icon.large

            color: profiles.current === text
                ? Colours.palette.m3onPrimary
                : Colours.palette.m3onSurfaceVariant

            fill: profiles.current === text ? 1 : 0

            Behavior on fill {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }
    }
}
