pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.services
import qs.utils

// The output device. Opens SoundPanel.qml under it
StyledRect {
    id: root

    required property var props
    readonly property bool expanded: props.openCard === "sound"

    implicitHeight: layout.implicitHeight + Tokens.padding.small * 2

    radius: Tokens.rounding.extraLarge
    color: expanded ? Colours.palette.secondaryContainer : Colours.tPalette.surfaceContainer
    clip: true

    StateLayer {
        onClicked: root.props.openCard = root.expanded ? "" : "sound"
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
                color: root.expanded ? Colours.palette.primary : Colours.layer(Colours.palette.surfaceContainerHighest, 2)

                MaterialIcon {
                    id: icon

                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 1
                    animate: true
                    text: AudioMirror.count > 0 ? "speaker_group" : Icons.getVolumeIcon(Audio.volume, Audio.muted)
                    color: root.expanded ? Colours.palette.onPrimary : AudioMirror.count > 0 ? Colours.palette.primary : Colours.palette.onSurfaceVariant
                    fontStyle: Tokens.font.icon.small
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("Sound")
                    font: Tokens.font.body.small
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: {
                        const name = Audio.sink?.description || Audio.sink?.name || Tr.tr("No output");
                        return AudioMirror.count > 0 ? `${name} +${AudioMirror.count}` : name;
                    }
                    color: Colours.palette.onSurfaceVariant
                    font: Tokens.font.label.small
                    elide: Text.ElideRight
                }
            }

            MaterialIcon {
                Layout.rightMargin: Tokens.padding.small
                text: "expand_more"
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
