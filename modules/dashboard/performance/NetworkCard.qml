import QtQuick
import QtQuick.Layouts
import Caelestia.Components
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.services

StyledRect {
    id: root

    color: Colours.tPalette.m3surfaceContainer
    radius: Tokens.rounding.extraLarge

    implicitWidth: Tokens.sizes.dashboard.perfNetworkCardWidth
    implicitHeight: Tokens.sizes.dashboard.perfNetworkCardHeight

    ServiceRef {
        service: NetworkUsage
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        anchors.topMargin: Tokens.padding.medium
        anchors.bottomMargin: Tokens.padding.medium
        spacing: 0

        RowLayout {
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: "swap_vert"
                color: Colours.palette.m3primary
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                text: Tr.tr("Network")
                font: Tokens.font.title.small
            }
        }

        // Body: stats on the left, a smaller graph on the right
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Tokens.spacing.medium

            ColumnLayout {
                Layout.alignment: Qt.AlignVCenter
                Layout.fillWidth: false // the graph takes the rest of the width
                spacing: Tokens.spacing.extraSmall

                Speed {
                    icon: "download"
                    label: Tr.trCtx("Download", "network throughput")
                    text: Units.formatBytes(NetworkUsage.downloadSpeed ?? 0, true)
                    colour: Colours.palette.m3tertiary
                }

                Speed {
                    icon: "upload"
                    label: Tr.trCtx("Upload", "network throughput")
                    text: Units.formatBytes(NetworkUsage.uploadSpeed ?? 0, true)
                    colour: Colours.palette.m3secondary
                }

                Speed {
                    icon: "history"
                    label: Tr.trCtx("Total", "total network data transferred")
                    // TRANSLATORS: %1 = downloaded total, %2 = uploaded total
                    text: Tr.tr("↓%1 ↑%2").arg(Units.formatBytes(NetworkUsage.downloadTotal ?? 0)).arg(Units.formatBytes(NetworkUsage.uploadTotal ?? 0))
                    colour: Colours.palette.m3onSurfaceVariant
                }
            }

            // Sparkline graph (about half the card height, centred beside the stats)
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 64
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 1

                SparklineItem {
                    id: sparkline

                    property real targetMax: 1024
                    property real smoothMax: targetMax

                    anchors.fill: parent
                    line1: NetworkUsage.uploadBuffer
                    line1Color: Colours.palette.m3secondary
                    line1FillAlpha: 0.15
                    line2: NetworkUsage.downloadBuffer
                    line2Color: Colours.palette.m3tertiary
                    line2FillAlpha: 0.2
                    maxValue: smoothMax
                    historyLength: NetworkUsage.historyLength

                    Connections {
                        function onValuesChanged(): void {
                            sparkline.targetMax = Math.max(NetworkUsage.downloadBuffer.maximum, NetworkUsage.uploadBuffer.maximum, 1024);
                            slideAnim.restart();
                        }

                        target: NetworkUsage.downloadBuffer
                    }

                    NumberAnimation {
                        id: slideAnim

                        target: sparkline
                        property: "slideProgress"
                        from: 0
                        to: 1
                        easing.type: Easing.Linear
                        duration: GlobalConfig.dashboard.resourceUpdateInterval
                    }

                    Behavior on smoothMax {
                        Anim {}
                    }
                }

                // "Collecting data" placeholder
                StyledText {
                    anchors.centerIn: parent
                    text: Tr.tr("Collecting data...")
                    font: Tokens.font.body.small
                    color: Colours.palette.m3outline
                    visible: NetworkUsage.downloadBuffer.count < 2
                }
            }
        }
    }

    // Icon with a small label above a value; fixed width so values changing length don't move anything
    component Speed: RowLayout {
        id: speed

        required property string icon
        required property string label
        required property string text
        required property color colour

        spacing: Tokens.spacing.small

        MaterialIcon {
            text: speed.icon
            color: speed.colour
            fontStyle: Tokens.font.icon.medium
        }

        ColumnLayout {
            Layout.preferredWidth: 132
            spacing: -2

            StyledText {
                text: speed.label
                font: Tokens.font.label.small
                color: Colours.palette.m3onSurfaceVariant
            }

            StyledText {
                Layout.fillWidth: true
                text: speed.text
                elide: Text.ElideRight
                font: Tokens.font.body.builders.small.weight(Font.DemiBold).build()
                color: speed.colour
            }
        }
    }
}
