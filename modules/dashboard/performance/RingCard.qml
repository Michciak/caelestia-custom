import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.utils

// Compact gauge card: title, a ring with the usage and one detail line inside,
// and a caption (model name, amount used) under the ring.
StyledRect {
    id: root

    required property string icon
    required property string label
    required property color accent
    required property real value // 0..1
    property string detail // inside the ring, under the percentage (e.g. temperature)
    property string caption // under the ring (e.g. model name)
    property bool alert // colours the detail as an error (e.g. too hot)
    property string actionIcon // optional small button in the header (e.g. switch disk)

    signal actionClicked

    color: Colours.tPalette.m3surfaceContainer
    radius: Tokens.rounding.extraLarge

    implicitWidth: Math.max(185, ring.implicitWidth + Tokens.padding.large * 2, header.implicitWidth + Tokens.padding.large * 2)
    implicitHeight: layout.implicitHeight + Tokens.padding.medium * 2

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: Tokens.padding.medium
        anchors.leftMargin: Tokens.padding.large
        anchors.rightMargin: Tokens.padding.large
        spacing: Tokens.spacing.extraSmall

        RowLayout {
            id: header

            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: root.icon
                color: root.accent
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                Layout.fillWidth: true
                text: root.label
                elide: Text.ElideRight
                font: Tokens.font.title.small
            }

            IconButton {
                visible: root.actionIcon !== ""
                isRound: true
                icon: root.actionIcon
                type: IconButton.Text
                font: Tokens.font.icon.builders.small.build()
                padding: Tokens.padding.extraSmall
                onClicked: root.actionClicked()
            }
        }

        CircularProgress {
            id: ring

            Layout.alignment: Qt.AlignHCenter
            Layout.fillHeight: true
            implicitSize: 104
            startAngle: -225
            sweepAngle: 270
            fgColour: root.accent
            value: isNaN(root.value) ? 0 : root.value

            Behavior on clampedVal {
                Anim {}
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 0

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: isNaN(root.value) ? "..." : Strings.percentOne(root.value)
                    font: Tokens.font.title.builders.large.width(90).build()
                    color: root.accent
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.detail !== ""
                    text: root.detail
                    font: Tokens.font.body.small
                    color: root.alert ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: root.caption !== ""
            horizontalAlignment: Text.AlignHCenter
            text: root.caption
            elide: Text.ElideRight
            font: Tokens.font.body.small
            color: Colours.palette.m3onSurfaceVariant
        }
    }
}
