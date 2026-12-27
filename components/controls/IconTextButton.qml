import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.Scheme
import qs.components

ButtonBase {
    id: root

    property alias icon: iconLabel.text
    property alias text: label.text
    property alias spacing: row.spacing
    // How much of the text is there, 0 leaves only the icon
    property real labelReveal: 1

    readonly property alias iconLabel: iconLabel
    readonly property alias label: label

    horizontalPadding: Tokens.padding.medium
    verticalPadding: Tokens.padding.small

    activeColour: type === TextButton.Filled ? Colours.palette.primary : Colours.palette.secondary
    inactiveColour: {
        if (!isToggle && type === TextButton.Filled)
            return Colours.palette.primary;
        return type === TextButton.Filled ? Colours.tPalette.surfaceContainer : Colours.palette.secondaryContainer;
    }
    activeOnColour: {
        if (type === TextButton.Text)
            return Colours.palette.primary;
        return type === TextButton.Filled ? Colours.palette.onPrimary : Colours.palette.onSecondary;
    }
    inactiveOnColour: {
        if (!isToggle && type === TextButton.Filled)
            return Colours.palette.onPrimary;
        if (type === TextButton.Text)
            return Colours.palette.primary;
        return type === TextButton.Filled ? Colours.palette.onSurface : Colours.palette.onSecondaryContainer;
    }

    implicitWidth: row.implicitWidth + horizontalPadding * 2
    implicitHeight: row.implicitHeight + verticalPadding * 2

    RowLayout {
        id: row

        anchors.centerIn: parent
        spacing: Tokens.spacing.small

        MaterialIcon {
            id: iconLabel

            Layout.alignment: Qt.AlignVCenter
            color: root.onColour
            fill: root.internalChecked ? 1 : 0
            fontStyle: {
                const f = Qt.font(root.font);
                f.pointSize = Math.round(root.font.pointSize * 1.2);
                return f;
            }

            Behavior on fill {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }

        StyledText {
            id: label

            Layout.alignment: Qt.AlignVCenter
            Layout.topMargin: 1
            Layout.preferredWidth: root.labelReveal < 1 ? implicitWidth * root.labelReveal : -1
            visible: root.labelReveal > 0
            opacity: root.labelReveal
            clip: root.labelReveal < 1
            color: root.onColour
            font: root.font
        }
    }
}
