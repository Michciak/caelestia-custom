import QtQuick
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components

// The button under a list that has more rows than it shows. Its arrow is on the other side than the icons of the rows
StyledRect {
    id: root

    property bool shown: true // In a SmoothColumn
    property bool expanded

    signal clicked

    implicitHeight: 40
    radius: Tokens.rounding.full

    StateLayer {
        onClicked: root.clicked()
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: Tokens.padding.large
        animate: true
        text: root.expanded ? Tr.trCtx("Show less", "button") : Tr.trCtx("Show all", "button")
    }

    MaterialIcon {
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: Tokens.padding.small
        text: "expand_more"
        color: Colours.palette.onSurfaceVariant
        renderType: Text.CurveRendering // Jagged while it turns otherwise
        rotation: root.expanded ? 180 : 0

        Behavior on rotation {
            Anim {}
        }
    }
}
