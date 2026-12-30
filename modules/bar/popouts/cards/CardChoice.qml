pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import Caelestia.Scheme
import qs.components

// A few choices in one pill, with a thumb that slides to the one that is on
StyledRect {
    id: root

    required property var choices // Each with an icon or a text
    required property int current // -1 for none of them
    property int hovered: -1 // The one the pointer is over

    readonly property real inset: Tokens.padding.extraSmall
    readonly property real choiceWidth: (width - inset * 2) / Math.max(1, choices.length)
    // Where the thumb is. When none is on it fades out where it was
    property int last

    signal picked(index: int)

    implicitHeight: 44
    radius: Tokens.rounding.full
    color: Colours.layer(Colours.palette.surfaceContainerHighest, 2)

    onCurrentChanged: {
        if (current >= 0)
            last = current;
    }

    StyledRect {
        // Animated instead of x, which also changes when the pill gets its width
        property real at: root.last

        x: root.inset + at * root.choiceWidth
        y: root.inset
        implicitWidth: root.choiceWidth
        implicitHeight: root.height - root.inset * 2
        radius: Tokens.rounding.full
        color: Colours.palette.primary
        opacity: root.current >= 0 ? 1 : 0

        Behavior on at {
            Anim {}
        }

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    Row {
        anchors.fill: parent
        anchors.margins: root.inset

        Repeater {
            model: root.choices

            Item {
                id: choice

                required property var modelData
                required property int index
                readonly property bool selected: root.current === index
                readonly property color colour: selected ? Colours.palette.onPrimary : Colours.palette.onSurfaceVariant

                width: root.choiceWidth
                height: parent.height

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered)
                            root.hovered = choice.index;
                        else if (root.hovered === choice.index)
                            root.hovered = -1;
                    }
                }

                StateLayer {
                    radius: Tokens.rounding.full
                    color: choice.selected ? Colours.palette.onPrimary : Colours.palette.onSurface
                    onClicked: root.picked(choice.index)
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 1
                    text: choice.modelData.icon ?? ""
                    color: choice.colour
                    fill: choice.selected ? 1 : 0

                    Behavior on fill {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }
                }

                StyledText {
                    anchors.centerIn: parent
                    text: choice.modelData.text ?? ""
                    color: choice.colour
                }
            }
        }
    }
}
