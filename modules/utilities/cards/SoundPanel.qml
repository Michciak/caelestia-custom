pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.components.widgets
import qs.services

// Which device to play on, extra ones to play on alongside it, and every app's own volume
ColumnLayout {
    id: root

    spacing: Tokens.spacing.medium

    ButtonGroup {
        id: outputs
    }

    Repeater {
        model: Audio.sinks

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
                implicitHeight: 36
                checkedRadius: height / 2
                checked: AudioMirror.isMirrored(output.modelData)
                onClicked: AudioMirror.toggle(output.modelData)
            }
        }
    }

    StyledText {
        Layout.fillWidth: true
        text: Audio.playbackStreams.length > 0 ? Tr.tr("App volumes") : Tr.tr("No apps playing audio")
        color: Colours.palette.onSurfaceVariant
        font: Tokens.font.body.small
    }

    Repeater {
        model: Audio.playbackStreams.slice(0, 5)

        AppVolumeRow {
            Layout.fillWidth: true
        }
    }
}
