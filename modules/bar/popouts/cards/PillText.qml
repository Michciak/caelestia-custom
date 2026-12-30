import QtQuick
import Caelestia.Config
import qs.components

// What is written on a pill: a label, a value and maybe an icon. On one that fills up it is drawn twice, the second
// time inside the fill, which then covers just a part of it
Row {
    id: root

    property string label
    property string value
    property string icon
    required property color color

    leftPadding: Tokens.padding.large
    spacing: Tokens.spacing.small

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        animate: true
        text: root.label
        color: root.color
    }

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: root.value
        color: root.color
    }

    MaterialIcon {
        anchors.verticalCenter: parent.verticalCenter
        visible: text
        text: root.icon
        color: root.color
        fill: 1
    }
}
