pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.components.widgets
import qs.services
import qs.utils

// The output device, extra devices to play on alongside it, and every app's own volume. Folded to one line
// until it is opened
StyledRect {
    id: root

    required property var props
    readonly property bool expanded: props.openCard === "sound"
    // Half a row wide while folded
    readonly property real pad: expanded ? Tokens.padding.large : Tokens.padding.small
    readonly property real nonAnimHeight: layout.implicitHeight + pad * 2

    implicitHeight: nonAnimHeight

    radius: Tokens.rounding.large
    color: Colours.tPalette.m3surfaceContainer
    clip: true

    ButtonGroup {
        id: outputs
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
                color: !root.expanded ? "transparent" : AudioMirror.count > 0 ? Colours.palette.m3secondary : Colours.palette.m3secondaryContainer

                MaterialIcon {
                    id: icon

                    anchors.centerIn: parent
                    animate: true
                    text: AudioMirror.count > 0 ? "speaker_group" : Icons.getVolumeIcon(Audio.volume, Audio.muted)
                    color: !root.expanded ? Colours.palette.m3onSurfaceVariant : AudioMirror.count > 0 ? Colours.palette.m3onSecondary : Colours.palette.m3onSecondaryContainer
                    fontStyle: root.expanded ? Tokens.font.icon.large : Tokens.font.icon.medium
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("Sound")
                    font: root.expanded ? Tokens.font.body.medium : Tokens.font.body.small
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: {
                        const name = Audio.sink?.description || Audio.sink?.name || Tr.tr("No output");
                        return AudioMirror.count > 0 ? `${name} +${AudioMirror.count}` : name;
                    }
                    color: Colours.palette.m3onSurfaceVariant
                    font: root.expanded ? Tokens.font.body.small : Tokens.font.label.small
                    elide: Text.ElideRight
                }
            }

            IconButton {
                icon: root.expanded ? "unfold_less" : "unfold_more"
                type: IconButton.Text
                isRound: true
                onClicked: root.props.openCard = root.expanded ? "" : "sound"
            }
        }

        Repeater {
            model: root.expanded ? Audio.sinks : []

            RowLayout {
                id: output

                required property PwNode modelData
                readonly property bool isOutput: Audio.sink?.id === modelData.id

                Layout.fillWidth: true
                spacing: Tokens.spacing.extraSmall

                StyledRadioButton {
                    Layout.fillWidth: true
                    ButtonGroup.group: outputs
                    checked: output.isOutput
                    onClicked: Audio.setAudioSink(output.modelData)
                    text: output.modelData.description || output.modelData.name
                }

                // Also play here, alongside the output (services/AudioMirror.qml)
                IconButton {
                    visible: !output.isOutput
                    icon: "speaker_group"
                    type: IconButton.Tonal
                    isRound: true
                    isToggle: true
                    font: Tokens.font.icon.small
                    checked: AudioMirror.isMirrored(output.modelData)
                    onClicked: AudioMirror.toggle(output.modelData)
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: root.expanded
            text: Audio.playbackStreams.length > 0 ? Tr.tr("App volumes") : Tr.tr("No apps playing audio")
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.small
        }

        Repeater {
            model: root.expanded ? Audio.playbackStreams.slice(0, 5) : []

            AppVolumeRow {
                Layout.fillWidth: true
            }
        }
    }

    Behavior on implicitHeight {
        Anim {}
    }
}
