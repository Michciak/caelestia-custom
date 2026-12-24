import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.services
import qs.utils
import qs.modules.dashboard.performance

Item {
    id: root

    // Shorter hardware names for the small gauge cards: drop the vendor prefix and
    // a trailing "w/ ..." (e.g. "AMD Ryzen AI Max+ 392 w/ Radeon 8060S" -> "Ryzen AI Max+ 392")
    function shortName(name: string): string {
        return (name || "").replace(/^(AMD|Intel(\(R\))?|NVIDIA)\s+/i, "").replace(/\s+w\/.*$/i, "").replace(/\(TM\)|\(R\)/gi, "").trim();
    }

    // Switch the storage card to the next disk
    function nextDisk(): void {
        const disks = Storage.disks;
        const n = disks.length;
        if (n < 2)
            return;
        let i = 0;
        for (; i < n; i++)
            if (disks[i] === Storage.primaryDisk)
                break;
        Storage.manualPrimaryDisk = disks[(i + 1) % n];
    }

    implicitWidth: placeholder.active ? Tokens.sizes.dashboard.perfPlaceholderWidth : content.implicitWidth
    implicitHeight: placeholder.active ? placeholder.implicitHeight + Tokens.padding.extraLarge * 2 : content.implicitHeight

    Loader {
        id: placeholder

        anchors.centerIn: parent
        active: !Config.dashboard.performance.showCpu && !(Config.dashboard.performance.showGpu && Gpu.type !== GpuType.None) && !Config.dashboard.performance.showMemory && !Config.dashboard.performance.showStorage && !Config.dashboard.performance.showNetwork && !(UPower.displayDevice.isLaptopBattery && Config.dashboard.performance.showBattery)
        asynchronous: true

        sourceComponent: ColumnLayout {
            spacing: Tokens.spacing.medium

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                text: "tune"
                fontStyle: Tokens.font.icon.builders.extraLarge.scale(2).build()
                color: Colours.palette.m3onSurfaceVariant
            }

            StyledText {
                Layout.topMargin: -Tokens.spacing.small
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("No widgets enabled")
                font: Tokens.font.title.large
                color: Colours.palette.m3onSurface
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("Enable widgets in the dashboard settings")
                font: Tokens.font.body.small
                color: Colours.palette.m3onSurfaceVariant
            }
        }
    }

    RowLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Tokens.spacing.medium
        visible: !placeholder.active

        ColumnLayout {
            id: mainColumn

            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            // Top row: CPU, GPU and Memory ring gauges
            RowLayout {
                Layout.fillHeight: true
                spacing: Tokens.spacing.medium
                visible: cpuCard.active || gpuCard.active || memoryCard.active

                WrappedLoader {
                    id: cpuCard

                    active: Config.dashboard.performance.showCpu

                    sourceComponent: RingCard {
                        icon: "memory"
                        label: Tr.tr("CPU")
                        caption: root.shortName(Cpu.name)
                        value: Cpu.percentage
                        detail: Units.formatSensorTemp(Cpu.temperature)
                        alert: Cpu.temperature > 90
                        accent: Colours.palette.m3primary

                        ServiceRef {
                            service: Cpu
                        }
                    }
                }

                WrappedLoader {
                    id: gpuCard

                    active: Config.dashboard.performance.showGpu && Gpu.type !== GpuType.None

                    sourceComponent: RingCard {
                        icon: "desktop_windows"
                        label: Tr.tr("GPU")
                        caption: root.shortName(Gpu.name) || (Gpu.detecting ? Tr.tr("Detecting GPU...") : Tr.trCtx("None", "GPU name"))
                        value: Gpu.percentage
                        detail: Units.formatSensorTemp(Gpu.temperature)
                        alert: Gpu.temperature > 90
                        accent: Colours.palette.m3secondary

                        ServiceRef {
                            service: Gpu
                        }
                    }
                }

                WrappedLoader {
                    id: memoryCard

                    active: Config.dashboard.performance.showMemory

                    sourceComponent: RingCard {
                        icon: "memory_alt"
                        label: Tr.tr("Memory")
                        caption: Units.formatKibUsage(Memory.used, Memory.total)
                        value: Memory.percentage
                        accent: Colours.palette.m3tertiary

                        ServiceRef {
                            service: Memory
                        }
                    }
                }
            }

            // Bottom row: storage gauge and network (with its graph)
            RowLayout {
                spacing: Tokens.spacing.medium
                visible: storageCard.active || networkCard.active

                WrappedLoader {
                    id: storageCard

                    Layout.fillWidth: false
                    active: Config.dashboard.performance.showStorage
                    sourceComponent: RingCard {
                        readonly property var disk: Storage.primaryDisk

                        icon: "hard_drive"
                        label: Tr.tr("Storage")
                        caption: disk ? Units.formatKibUsage(disk.used, disk.total) : Tr.tr("No disks detected")
                        detail: Tr.trCtx("Used", "storage used")
                        value: disk?.perc ?? 0
                        accent: Colours.palette.m3secondary
                        actionIcon: Storage.disks.length > 1 ? "swap_horiz" : ""
                        onActionClicked: root.nextDisk()

                        ServiceRef {
                            service: Storage
                        }
                    }
                }

                WrappedLoader {
                    id: networkCard

                    active: Config.dashboard.performance.showNetwork
                    sourceComponent: NetworkCard {}
                }
            }
        }

        WrappedLoader {
            Layout.fillWidth: false
            active: UPower.displayDevice.isLaptopBattery && Config.dashboard.performance.showBattery
            sourceComponent: BatteryTank {}
        }
    }

    component WrappedLoader: Loader {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: active
    }
}
