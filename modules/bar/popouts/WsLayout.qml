pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services
import qs.modules.bar.components.workspaces

// Layout menu of a workspace, a cross like the PS3's: layouts across, the variants of the picked one
// below it. A layout's own icon is its first variant, so the column has only the others.
Item {
    id: root

    required property PopoutState popouts

    readonly property string ws: popouts.workspace
    readonly property var pick: WsLayouts.pickFor(ws)
    readonly property int layoutIdx: pick[0]
    readonly property int variantIdx: pick[1]
    readonly property var variants: WsLayouts.layouts[layoutIdx].variants

    readonly property real cellWidth: Tokens.sizes.bar.innerWidth + Tokens.padding.small
    readonly property real cellHeight: Tokens.sizes.bar.innerWidth - Tokens.padding.small

    // For the background: only the row and the column are filled
    readonly property real rowHeight: cellHeight
    readonly property real columnX: column.x
    readonly property real columnWidth: cellWidth

    function handleKey(key: int): bool {
        const count = WsLayouts.layouts.length;
        if (key === Qt.Key_Left)
            WsLayouts.set(ws, (layoutIdx + count - 1) % count, 0);
        else if (key === Qt.Key_Right)
            WsLayouts.set(ws, (layoutIdx + 1) % count, 0);
        else if (key === Qt.Key_Up)
            WsLayouts.set(ws, layoutIdx, Math.max(0, variantIdx - 1));
        else if (key === Qt.Key_Down)
            WsLayouts.set(ws, layoutIdx, Math.min(variants.length - 1, variantIdx + 1));
        else if (key === Qt.Key_Return || key === Qt.Key_Enter)
            popouts.hasCurrent = false;
        else
            return false;
        return true;
    }

    implicitWidth: cellWidth * WsLayouts.layouts.length
    implicitHeight: cellHeight * variants.length

    // The menu belongs to the workspace it was opened on
    Connections {
        function onFocusedWorkspaceChanged(): void {
            root.popouts.hasCurrent = false;
        }

        function onFocusedSpecialWorkspaceChanged(): void {
            root.popouts.hasCurrent = false;
        }

        target: Hypr
    }

    Row {
        Repeater {
            model: WsLayouts.layouts

            Cell {
                required property var modelData
                required property int index

                rects: modelData.variants[0].rects
                current: index === root.layoutIdx
                selected: current && root.variantIdx === 0
                onClicked: WsLayouts.set(root.ws, index, 0)
            }
        }
    }

    Column {
        id: column

        x: root.layoutIdx * root.cellWidth
        y: root.cellHeight

        Repeater {
            model: root.variants.slice(1)

            Cell {
                required property var modelData
                required property int index

                rects: modelData.rects
                current: selected
                selected: root.variantIdx === index + 1
                onClicked: WsLayouts.set(root.ws, root.layoutIdx, index + 1)
            }
        }

        Behavior on x {
            Anim {}
        }
    }

    component Cell: StyledRect {
        id: cell

        required property var rects
        property bool current // Its layout is the one in use
        property bool selected

        signal clicked

        implicitWidth: root.cellWidth
        implicitHeight: root.cellHeight
        radius: Tokens.rounding.medium
        color: selected ? Colours.palette.secondaryContainer : "transparent"

        StateLayer {
            radius: cell.radius
            color: Colours.palette.onSurface
            onClicked: cell.clicked()
        }

        LayoutGlyph {
            anchors.centerIn: parent
            width: 24
            height: 16
            rects: cell.rects
            color: cell.current ? Colours.palette.primary : Colours.palette.onSurfaceVariant
        }
    }
}
