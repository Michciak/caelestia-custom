pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.Scheme
import qs.components

// An entry of a tray menu
StyledRect {
    id: root

    required property QsMenuEntry modelData

    signal clicked

    width: parent?.width ?? 0
    implicitHeight: 36
    radius: Tokens.rounding.full

    StateLayer {
        disabled: !root.modelData.enabled
        onClicked: root.clicked()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.padding.medium
        anchors.rightMargin: Tokens.padding.small
        spacing: Tokens.spacing.small

        Loader {
            active: root.modelData.icon !== ""
            visible: active
            sourceComponent: IconImage {
                asynchronous: true
                implicitSize: 20
                source: root.modelData.icon
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: root.modelData.text
            color: root.modelData.enabled ? Colours.palette.onSurface : Colours.palette.outline
            elide: Text.ElideRight
        }

        MaterialIcon {
            visible: root.modelData.hasChildren
            text: "chevron_right"
            color: root.modelData.enabled ? Colours.palette.onSurfaceVariant : Colours.palette.outline
        }
    }
}
