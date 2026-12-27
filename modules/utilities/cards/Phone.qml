pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.misc
import qs.services
import qs.utils

StyledRect {
    id: root

    required property var props
    readonly property bool expanded: props.openCard === "phone" && KdeConnect.devices.length > 0
    // There is something to open, or the daemon can be started
    readonly property bool usable: KdeConnect.devices.length > 0 || (!KdeConnect.available && KdeConnect.installed)
    // The one the folded card is about, and drops on it go to
    readonly property var main: KdeConnect.devices.find(d => d.paired) ?? null

    implicitHeight: layout.implicitHeight + Tokens.padding.small * 2

    radius: Tokens.rounding.extraLarge
    color: expanded ? Colours.palette.secondaryContainer : Colours.tPalette.surfaceContainer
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
        enabled: root.main !== null
        onFilesDropped: urls => KdeConnect.share(root.main.id, urls.map(u => Shelf.toUri(Paths.toLocalFile(u))))
    }

    StateLayer {
        disabled: !root.usable
        onClicked: {
            if (KdeConnect.available)
                root.props.openCard = root.expanded ? "" : "phone";
            else
                KdeConnect.startDaemon();
        }
    }

    ColumnLayout {
        id: layout

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Tokens.padding.small
        spacing: Tokens.spacing.medium

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            StyledRect {
                implicitWidth: implicitHeight
                implicitHeight: 40

                radius: Tokens.rounding.full
                color: cardDrop.containsDrag ? Colours.palette.primaryContainer : root.expanded ? Colours.palette.primary : Colours.layer(Colours.palette.surfaceContainerHighest, 2)

                MaterialIcon {
                    id: icon

                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 1
                    text: cardDrop.containsDrag ? "file_download" : "smartphone"
                    color: cardDrop.containsDrag ? Colours.palette.onPrimaryContainer : root.expanded ? Colours.palette.onPrimary : Colours.palette.onSurfaceVariant
                    fontStyle: Tokens.font.icon.small
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: root.main?.name ?? Tr.tr("Phone")
                    font: Tokens.font.body.small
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
                        if (root.main.battery < 0)
                            return Tr.tr("Drop files to send");
                        return root.main.charging ? Tr.tr("%1% · charging").arg(root.main.battery) : `${root.main.battery}%`;
                    }
                    color: Colours.palette.onSurfaceVariant
                    font: Tokens.font.label.small
                    elide: Text.ElideRight
                }
            }

            MaterialIcon {
                Layout.rightMargin: Tokens.padding.small
                visible: root.usable
                text: KdeConnect.available ? "expand_more" : "play_arrow"
                color: Colours.palette.onSurfaceVariant
                fontStyle: Tokens.font.icon.small
                rotation: root.expanded ? 180 : 0

                Behavior on rotation {
                    Anim {}
                }
            }
        }
    }
}
