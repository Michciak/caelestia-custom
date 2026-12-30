import QtQuick
import Caelestia.Config
import qs.components
import qs.components.containers

// The rows of a list in a card (CardRow.qml), which move when their order changes and fade in and out
Item {
    id: root

    property bool shown: true // In a SmoothColumn
    readonly property int most: 10
    property int rows: most // In sight. The others wait below the edge, or are scrolled to when there are more than most
    property alias model: list.model
    property alias delegate: list.delegate
    readonly property alias count: list.count

    // How far there is more above and below of what is in sight
    property real above: list.interactive && !list.atYBeginning ? 1 : 0
    property real below: list.interactive && !list.atYEnd ? 1 : 0

    function heightOf(rows: int): real {
        return Math.max(0, rows * (40 + list.spacing) - list.spacing);
    }

    // A row next to an edge with more behind it fades. Fading the list as a whole would blur the text in it
    function opacityAt(y: real): real {
        const top = (y + 20 - list.contentY) / (40 + list.spacing);
        const bottom = list.height / (40 + list.spacing) - top;
        return Math.min(1, 1 - above * (1 - Math.max(0, top)), 1 - below * (1 - Math.max(0, bottom)));
    }

    function toTop(): void {
        list.cancelFlick();
        scroll.restart();
    }

    // Counted instead of contentHeight, which is an estimate until all of the rows are there
    implicitHeight: heightOf(Math.min(list.count, rows))
    clip: true

    onRowsChanged: toTop()

    Behavior on above {
        Anim {
            type: Anim.SlowEffects
        }
    }

    Behavior on below {
        Anim {
            type: Anim.SlowEffects
        }
    }

    Anim {
        id: scroll

        target: list
        property: "contentY"
        to: list.originY
    }

    StyledListView {
        id: list

        anchors.left: parent.left
        anchors.right: parent.right
        // Always the same: a ListView that is resized drops the rows that are fading out
        height: root.heightOf(root.most)
        interactive: root.rows === root.most && count > root.most
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: interactive ? 320 : 0
        spacing: Tokens.spacing.extraSmall

        add: Transition {
            Anim {
                property: "opacity"
                type: Anim.DefaultEffects
                from: 0
                to: 1
            }
            Anim {
                property: "scale"
                from: 0.7
                to: 1
            }
        }

        remove: Transition {
            Anim {
                property: "opacity"
                type: Anim.DefaultEffects
                to: 0
            }
            Anim {
                property: "scale"
                type: Anim.DefaultEffects
                to: 0.7
            }
        }

        move: displaced
        displaced: Transition {
            Anim {
                property: "y"
            }
            // In case one was still fading in
            Anim {
                properties: "opacity,scale"
                type: Anim.DefaultEffects
                to: 1
            }
        }
    }
}
