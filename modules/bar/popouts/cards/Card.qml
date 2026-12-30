import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.Scheme
import qs.components

// A card like the ones of the utilities panel, what is put inside goes in a column
StyledRect {
    id: root

    default property alias content: column.content
    property alias spacing: column.spacing
    property bool shown: true // In a SmoothColumn
    property bool active // Filled, for something that is turned on
    property bool clickable
    property bool dimmed // Of no use at the moment

    signal clicked

    Layout.fillWidth: true
    Layout.preferredWidth: 1 // Side by side, they share the width evenly
    implicitHeight: column.implicitHeight + Tokens.padding.small * 2

    radius: Tokens.rounding.extraLarge
    color: active ? Colours.palette.secondaryContainer : Colours.tPalette.surfaceContainer
    opacity: dimmed ? 0.5 : 1
    clip: true

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    StateLayer {
        disabled: !root.clickable
        onClicked: root.clicked()
    }

    SmoothColumn {
        id: column

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Tokens.padding.small
        spacing: Tokens.spacing.small
    }
}
