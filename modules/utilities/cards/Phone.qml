pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.components.misc
import qs.services
import qs.utils

StyledRect {
    id: root

    required property ScreenState screenState
    required property var props
    readonly property bool expanded: props.openCard === "phone" && KdeConnect.devices.length > 0
    // The one the folded card is about, and drops on it go to
    readonly property var main: KdeConnect.devices.find(d => d.paired) ?? null
    // Half a row wide while folded
    readonly property real pad: expanded ? Tokens.padding.large : Tokens.padding.small
    readonly property real nonAnimHeight: layout.implicitHeight + pad * 2

    implicitHeight: nonAnimHeight

    radius: Tokens.rounding.large
    color: Colours.tPalette.m3surfaceContainer
    clip: true

    Ref {
        service: KdeConnect
    }

    // USB connections and a daemon started elsewhere aren't announced
    Timer {
        running: true
        repeat: true
        interval: 10000
        onTriggered: KdeConnect.refresh()
    }

    FileDrop {
        id: cardDrop

        anchors.fill: parent
        enabled: root.main !== null && !root.expanded
        onFilesDropped: urls => KdeConnect.share(root.main.id, urls.map(u => Shelf.toUri(Paths.toLocalFile(u))))
    }

    ColumnLayout {
        id: layout

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: root.pad
        anchors.leftMargin: root.expanded ? root.pad : Tokens.padding.medium
        spacing: Tokens.spacing.medium

        RowLayout {
            Layout.fillWidth: true
            spacing: root.expanded ? Tokens.spacing.medium : Tokens.spacing.small

            StyledRect {
                implicitWidth: implicitHeight
                implicitHeight: icon.implicitHeight + (root.expanded ? Tokens.padding.large : 0)

                radius: Tokens.rounding.full
                color: cardDrop.containsDrag ? Colours.palette.m3primaryContainer : root.expanded ? Colours.palette.m3secondaryContainer : "transparent"

                MaterialIcon {
                    id: icon

                    anchors.centerIn: parent
                    text: cardDrop.containsDrag ? "file_download" : "smartphone"
                    color: root.expanded ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                    fontStyle: root.expanded ? Tokens.font.icon.large : Tokens.font.icon.medium
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: root.expanded ? Tr.tr("Phone") : root.main?.name ?? Tr.tr("Phone")
                    font: root.expanded ? Tokens.font.body.medium : Tokens.font.body.small
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: {
                        if (!KdeConnect.available)
                            return KdeConnect.installed ? Tr.tr("Not running") : Tr.tr("No KDE Connect");
                        if (KdeConnect.devices.length === 0)
                            return Tr.tr("No phone in reach");
                        if (!root.main)
                            return Tr.tr("Pair a device to share files");
                        if (root.expanded || root.main.battery < 0)
                            return Tr.tr("Drop files to send");
                        return root.main.charging ? Tr.tr("%1% · charging").arg(root.main.battery) : `${root.main.battery}%`;
                    }
                    color: Colours.palette.m3onSurfaceVariant
                    font: root.expanded ? Tokens.font.body.small : Tokens.font.label.small
                    elide: Text.ElideRight
                }
            }

            IconButton {
                visible: KdeConnect.devices.length > 0 || (!KdeConnect.available && KdeConnect.installed)
                icon: !KdeConnect.available ? "play_arrow" : root.expanded ? "unfold_less" : "unfold_more"
                type: KdeConnect.available ? IconButton.Text : IconButton.Tonal
                isRound: true
                onClicked: {
                    if (KdeConnect.available)
                        root.props.openCard = root.expanded ? "" : "phone";
                    else
                        KdeConnect.startDaemon();
                }
            }
        }

        Repeater {
            // Keyed by id, so rows survive updates such as battery changes
            model: ScriptModel {
                values: root.expanded ? KdeConnect.devices.map(d => d.id) : []
            }

            StyledRect {
                id: device

                required property string modelData
                readonly property var info: KdeConnect.devices.find(d => d.id === modelData) ?? ({})
                property bool sent

                Layout.fillWidth: true
                implicitHeight: deviceLayout.implicitHeight + Tokens.padding.medium * 2

                radius: Tokens.rounding.medium
                color: drop.containsDrag ? Colours.palette.m3primaryContainer : Colours.layer(Colours.palette.m3surfaceContainerHigh, 2)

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
                            color: device.sent ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: device.info.name ?? ""
                            elide: Text.ElideRight
                        }

                        MaterialIcon {
                            visible: (device.info.battery ?? -1) >= 0
                            text: Icons.getBatteryIcon((device.info.battery ?? 0) / 100, device.info.charging ?? false)
                            color: (device.info.battery ?? 100) < 20 && !device.info.charging ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
                            fontStyle: Tokens.font.icon.small
                        }

                        StyledText {
                            visible: (device.info.battery ?? -1) >= 0
                            text: `${device.info.battery}%`
                            color: Colours.palette.m3onSurfaceVariant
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
                        color: Colours.palette.m3onSurfaceVariant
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
    }

    Behavior on implicitHeight {
        Anim {}
    }

    component Action: IconButton {
        Layout.fillWidth: true
        type: IconButton.Tonal
        isRound: true
    }
}
