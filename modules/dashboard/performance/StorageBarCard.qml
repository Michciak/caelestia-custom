pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.services
import qs.utils

// Compact storage card: title, the primary disk with a switch button,
// used / total, and a usage bar.
StyledRect {
    id: root

    readonly property color accent: Colours.palette.m3secondary
    readonly property var disk: Storage.primaryDisk
    readonly property real percentage: disk?.perc ?? 0

    function nextDisk(): void {
        const disks = Storage.disks;
        const n = disks.length;
        if (n < 2)
            return;
        let i = 0;
        for (; i < n; i++)
            if (disks[i] === disk)
                break;
        Storage.manualPrimaryDisk = disks[(i + 1) % n];
    }

    color: Colours.tPalette.m3surfaceContainer
    radius: Tokens.rounding.extraLarge

    implicitWidth: layout.implicitWidth + Tokens.padding.large * 2
    implicitHeight: layout.implicitHeight + Tokens.padding.medium * 2

    ServiceRef {
        service: Storage
    }

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.small

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: "hard_drive"
                color: root.accent
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                Layout.fillWidth: true
                text: Tr.tr("Storage")
                font: Tokens.font.title.small
            }

            StyledText {
                text: Strings.percentOne(root.percentage)
                font: Tokens.font.title.builders.small.weight(Font.DemiBold).build()
                color: root.accent
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            StyledText {
                Layout.fillWidth: true
                text: root.disk ? root.disk.mount : Tr.tr("No disks detected")
                elide: Text.ElideMiddle
                font: Tokens.font.body.small
                color: Colours.palette.m3onSurfaceVariant
            }

            IconButton {
                visible: Storage.disks.length > 1
                isRound: true
                icon: "swap_horiz"
                type: IconButton.Text
                font: Tokens.font.icon.builders.small.build()
                padding: Tokens.padding.extraSmall
                onClicked: root.nextDisk()
            }
        }

        // Usage bar
        StyledRect {
            Layout.fillWidth: true
            implicitHeight: 8
            radius: Tokens.rounding.full
            color: Colours.palette.m3outlineVariant

            StyledRect {
                width: parent.width * Math.min(1, Math.max(0, root.percentage))
                height: parent.height
                radius: Tokens.rounding.full
                color: root.accent

                Behavior on width {
                    Anim {}
                }
            }
        }

        StyledText {
            text: root.disk ? Units.formatKibUsage(root.disk.used, root.disk.total) : ""
            font: Tokens.font.body.medium
        }
    }
}
