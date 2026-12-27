pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.components.misc
import qs.services
import qs.utils

// Every device in reach, and what can be done with it
ColumnLayout {
    id: root

    required property ScreenState screenState

    spacing: Tokens.spacing.medium

    Repeater {
        // Keyed by id, so rows survive updates such as battery changes
        model: ScriptModel {
            values: KdeConnect.devices.map(d => d.id)
        }

        StyledRect {
            id: device

            required property string modelData
            readonly property var info: KdeConnect.devices.find(d => d.id === modelData) ?? ({})
            property bool sent

            Layout.fillWidth: true
            implicitHeight: deviceLayout.implicitHeight + Tokens.padding.medium * 2

            radius: Tokens.rounding.large
            color: drop.containsDrag ? Colours.palette.primaryContainer : Colours.layer(Colours.palette.surfaceContainerHigh, 2)

            Connections {
                function onShared(id: string): void {
                    if (id === device.modelData) {
                        device.sent = true;
                        sentTimer.restart();
                    }
                }

                target: KdeConnect
            }

            Timer {
                id: sentTimer

                interval: 2000
                onTriggered: device.sent = false
            }

            FileDrop {
                id: drop

                anchors.fill: parent
                enabled: device.info.paired ?? false
                onFilesDropped: urls => KdeConnect.share(device.modelData, urls.map(u => Shelf.toUri(Paths.toLocalFile(u))))
            }

            ColumnLayout {
                id: deviceLayout

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Tokens.padding.medium
                spacing: Tokens.spacing.small

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    MaterialIcon {
                        animate: true
                        text: drop.containsDrag ? "file_download" : device.sent ? "check" : device.info.type === "tablet" ? "tablet_android" : ["desktop", "laptop"].includes(device.info.type) ? "computer" : "smartphone"
                        color: device.sent ? Colours.palette.primary : Colours.palette.onSurfaceVariant
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: device.info.name ?? ""
                        elide: Text.ElideRight
                    }

                    MaterialIcon {
                        visible: (device.info.battery ?? -1) >= 0
                        text: Icons.getBatteryIcon((device.info.battery ?? 0) / 100, device.info.charging ?? false)
                        color: (device.info.battery ?? 100) < 20 && !device.info.charging ? Colours.palette.error : Colours.palette.onSurfaceVariant
                        fontStyle: Tokens.font.icon.small
                    }

                    StyledText {
                        visible: (device.info.battery ?? -1) >= 0
                        text: `${device.info.battery}%`
                        color: Colours.palette.onSurfaceVariant
                        font: Tokens.font.body.small
                    }
                }

                // Paired: what can be done with it
                RowLayout {
                    Layout.fillWidth: true
                    visible: device.info.paired ?? false
                    spacing: Tokens.spacing.small

                    Action {
                        icon: "upload_file"
                        onClicked: {
                            root.screenState.utilities = false;
                            root.screenState.sidebar = false;
                            KdeConnect.pickAndShare(device.modelData);
                        }
                    }

                    Action {
                        icon: "content_paste_go"
                        onClicked: KdeConnect.send("clipboard", device.modelData)
                    }

                    Action {
                        icon: KdeConnect.browsing === device.modelData ? "hourglass_top" : "folder_open"
                        disabled: KdeConnect.browsing !== ""
                        onClicked: KdeConnect.browse(device.modelData)
                    }

                    Action {
                        icon: "ring_volume"
                        onClicked: KdeConnect.send("ring", device.modelData)
                    }

                    Action {
                        visible: KdeConnect.canMirror
                        disabled: KdeConnect.adbDevices.length === 0
                        icon: "screen_share"
                        onClicked: KdeConnect.mirror()
                    }

                    Action {
                        icon: "link_off"
                        onClicked: KdeConnect.send("unpair", device.modelData)
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: !device.info.paired && (device.info.pairState ?? 0) > 0 && !!device.info.key
                    // TRANSLATORS: %1 = a short code shown on both devices
                    text: Tr.tr("Check that both show %1").arg(device.info.key ?? "")
                    color: Colours.palette.onSurfaceVariant
                    font: Tokens.font.body.small
                }

                // Not paired yet
                RowLayout {
                    Layout.fillWidth: true
                    visible: !(device.info.paired ?? true)
                    spacing: Tokens.spacing.small

                    TextButton {
                        Layout.fillWidth: true
                        visible: device.info.pairState !== KdeConnect.pairRequested
                        text: device.info.pairState === KdeConnect.pairRequestedByPeer ? Tr.tr("Accept") : Tr.tr("Pair")
                        isRound: true
                        onClicked: KdeConnect.send(device.info.pairState === KdeConnect.pairRequestedByPeer ? "acceptPairing" : "requestPairing", device.modelData)
                    }

                    TextButton {
                        Layout.fillWidth: true
                        visible: (device.info.pairState ?? 0) > 0
                        text: Tr.tr("Cancel")
                        type: TextButton.Tonal
                        isRound: true
                        onClicked: KdeConnect.send("cancelPairing", device.modelData)
                    }
                }
            }
        }
    }

    component Action: IconButton {
        Layout.fillWidth: true
        type: IconButton.Tonal
        isRound: true
    }
}
