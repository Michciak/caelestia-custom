pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.services
import qs.modules.launcher.services

// Row of folder shortcuts above the launcher's search bar
ListView {
    id: root

    required property ScreenState screenState

    implicitHeight: metrics.implicitHeight + Tokens.padding.small * 2
    orientation: ListView.Horizontal
    boundsBehavior: Flickable.StopAtBounds
    spacing: Tokens.spacing.small
    clip: true

    model: Folders.list

    MaterialIcon {
        id: metrics

        visible: false
        text: "folder"
        fontStyle: Tokens.font.icon.medium
    }

    delegate: StyledRect {
        id: chip

        required property var modelData

        implicitWidth: content.implicitWidth + Tokens.padding.large * 2
        implicitHeight: root.implicitHeight
        radius: Tokens.rounding.full
        color: Colours.tPalette.m3surfaceContainer

        StateLayer {
            radius: chip.radius
            onClicked: root.screenState.launcherFolder = chip.modelData.name
        }

        Row {
            id: content

            anchors.centerIn: parent
            spacing: Tokens.spacing.small

            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.modelData.icon
                color: Colours.palette.m3primary
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.modelData.name
                font: Tokens.font.body.medium
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.modelData.items.length
                font: Tokens.font.body.small
                color: Colours.palette.m3onSurfaceVariant
            }
        }
    }
}
