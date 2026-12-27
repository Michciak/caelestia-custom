pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.services

// A small map of the screen, with what would be captured outlined. With windows as the target, one can be chosen on it.
StyledRect {
    id: root

    required property ScreenState screenState
    required property string target
    // The window chosen on the map, null for one still to be picked
    property var chosen: null

    readonly property ShellScreen screen: (QsWindow.window as QsWindow)?.screen ?? null
    readonly property real ratio: width / (screen?.width ?? 1)
    readonly property var windows: {
        const mon = screen ? Hypr.monitorFor(screen) : null;
        if (!mon)
            return [];
        const ws = Hypr.specialWorkspaceFor(mon)?.address ?? mon.activeWorkspace?.address ?? "";
        // Floating ones last, on top
        return Hypr.toplevelsForWs(ws).filter(t => t.lastIpcObject?.at && t.lastIpcObject?.size).sort((a, b) => a.lastIpcObject.floating - b.lastIpcObject.floating);
    }
    readonly property var chosenIpc: target === "window" && windows.includes(chosen) ? chosen.lastIpcObject : null
    readonly property string geometry: chosenIpc ? `${chosenIpc.at[0]},${chosenIpc.at[1]} ${chosenIpc.size[0]}x${chosenIpc.size[1]}` : ""

    implicitHeight: Math.round(width * (screen ? screen.height / screen.width : 0.6) * 0.85)
    radius: Tokens.rounding.large
    color: Colours.palette.secondaryContainer
    clip: true

    // Cropped a little at the foot, so the map stays wide without growing tall
    Repeater {
        model: ScriptModel {
            values: root.windows
        }

        StyledRect {
            id: win

            required property var modelData
            readonly property var ipc: modelData.lastIpcObject
            readonly property bool isChosen: root.chosenIpc !== null && root.chosen === modelData
            readonly property string iconName: DesktopEntries.heuristicLookup(ipc?.class ?? "")?.icon ?? ""

            x: ((ipc?.at[0] ?? 0) - (root.screen?.x ?? 0)) * root.ratio
            y: ((ipc?.at[1] ?? 0) - (root.screen?.y ?? 0)) * root.height / (root.screen?.height ?? 1)
            width: (ipc?.size[0] ?? 0) * root.ratio
            height: (ipc?.size[1] ?? 0) * root.height / (root.screen?.height ?? 1)
            radius: Tokens.rounding.small / 2
            color: isChosen ? Colours.palette.primaryContainer : Colours.palette.surfaceContainerHighest
            border.width: isChosen ? 2 : 1
            border.color: isChosen ? Colours.palette.primary : Colours.palette.secondaryContainer

            IconImage {
                anchors.centerIn: parent
                asynchronous: true
                implicitSize: Math.min(32, Math.min(win.width, win.height) * 0.5)
                source: win.iconName && Quickshell.hasThemeIcon(win.iconName) ? Quickshell.iconPath(win.iconName) : ""
            }

            StateLayer {
                disabled: root.target !== "window"
                onClicked: root.chosen = win.isChosen ? null : win.modelData
            }
        }
    }

    // The whole screen
    StyledRect {
        anchors.fill: parent
        visible: root.target === "screen"
        radius: root.radius
        color: "transparent"
        border.width: 3
        border.color: Colours.palette.primary
    }

    // Four corners standing for the region drawn next
    Item {
        anchors.centerIn: parent
        width: parent.width * 0.5
        height: parent.height * 0.5
        visible: root.target === "region"

        Repeater {
            model: 4

            Item {
                id: corner

                required property int index
                readonly property bool atRight: index % 2 === 1
                readonly property bool atBottom: index > 1

                x: atRight ? parent.width - width : 0
                y: atBottom ? parent.height - height : 0
                width: 20
                height: 20

                Rectangle {
                    y: corner.atBottom ? parent.height - height : 0
                    width: parent.width
                    height: 3
                    radius: 2
                    color: Colours.palette.primary
                }

                Rectangle {
                    x: corner.atRight ? parent.width - width : 0
                    width: 3
                    height: parent.height
                    radius: 2
                    color: Colours.palette.primary
                }
            }
        }
    }

    StyledRect {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Tokens.padding.small
        implicitWidth: Math.min(hint.implicitWidth, root.width * 0.8) + Tokens.padding.medium * 2
        implicitHeight: hint.implicitHeight + Tokens.padding.extraSmall * 2
        radius: Tokens.rounding.full
        color: Colours.palette.surface

        StyledText {
            id: hint

            anchors.centerIn: parent
            width: Math.min(implicitWidth, root.width * 0.8)
            text: root.target === "screen" ? Tr.tr("The whole screen") : root.target === "region" ? Tr.tr("You draw the area next") : root.chosenIpc ? root.chosenIpc.title : Tr.tr("Choose a window here, or next")
            font: Tokens.font.body.small
            elide: Text.ElideRight
        }
    }
}
