pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.components.misc
import qs.services

// Screenshots and recordings. Folded, two tiles that start any capture in one click. Clicking a tile itself opens
// it into a viewfinder with every option; while recording, the time and the controls take the place of either.
StyledRect {
    id: root

    required property var props
    required property ScreenState screenState

    readonly property bool recording: Recorder.running
    readonly property bool expanded: props.openCard === "capture" && !recording
    readonly property bool video: props.captureMode === "video"
    readonly property real nonAnimHeight: (recording ? controls : expanded ? open : tiles).implicitHeight + Tokens.padding.medium * 2

    function take(mode: string, target: string, geometry: string): void {
        // Out of the picture first, capture.sh waits for it
        screenState.utilities = false;
        screenState.sidebar = false;
        Capture.take(mode, target, geometry);
    }

    function unfold(mode: string): void {
        props.captureMode = mode;
        props.openCard = "capture";
    }

    implicitHeight: nonAnimHeight

    radius: Tokens.rounding.extraLarge
    color: Colours.tPalette.m3surfaceContainer
    clip: true

    Ref {
        service: Recorder
    }

    // ---- Folded
    Face {
        id: tiles

        shown: !root.recording && !root.expanded

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            Tile {
                mode: "photo"
                icon: "photo_camera"
                title: Tr.tr("Screenshot")
                tileColour: Colours.palette.m3primaryContainer
                onTileColour: Colours.palette.m3onPrimaryContainer
            }

            Tile {
                mode: "video"
                icon: "videocam"
                title: Tr.tr("Record")
                tileColour: Colours.palette.m3secondaryContainer
                onTileColour: Colours.palette.m3onSecondaryContainer
            }
        }
    }

    // ---- Open
    Face {
        id: open

        property bool showList

        shown: root.expanded

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            Segments {
                Layout.fillWidth: true
                current: root.props.captureMode
                options: [
                    {
                        value: "photo",
                        icon: "photo_camera",
                        text: Tr.tr("Screenshot")
                    },
                    {
                        value: "video",
                        icon: "videocam",
                        text: Tr.tr("Record")
                    }
                ]
                onPicked: value => root.props.captureMode = value
            }

            IconButton {
                icon: "unfold_less"
                type: IconButton.Text
                isRound: true
                onClicked: root.props.openCard = ""
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: finder.implicitHeight

            Viewfinder {
                id: finder

                anchors.left: parent.left
                anchors.right: parent.right
                opacity: open.showList ? 0 : 1
                visible: opacity > 0
                screenState: root.screenState
                target: Capture.options.target

                Behavior on opacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }
            }

            Loader {
                anchors.fill: parent
                active: (open.showList && root.expanded) || opacity > 0
                enabled: open.showList
                opacity: open.showList ? 1 : 0

                Behavior on opacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }

                sourceComponent: RecordingList {
                    props: root.props
                    screenState: root.screenState
                    videos: root.video
                }
            }
        }

        Segments {
            Layout.fillWidth: true
            current: Capture.options.target
            options: [
                {
                    value: "screen",
                    icon: "monitor",
                    text: Tr.tr("Screen")
                },
                {
                    value: "window",
                    icon: "web_asset",
                    text: Tr.tr("Window")
                },
                {
                    value: "region",
                    icon: "screenshot_region",
                    text: Tr.tr("Region")
                }
            ]
            onPicked: value => {
                Capture.options.target = value;
                finder.chosen = null;
                open.showList = false;
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.extraSmall

            Option {
                key: "pointer"
                icon: "arrow_selector_tool"
                text: Tr.tr("Pointer")
            }

            Option {
                visible: !root.video
                key: "delay"
                icon: "timer_3"
                text: Tr.tr("Wait 3 s")
            }

            Option {
                visible: !root.video
                key: "edit"
                icon: "edit"
                text: Tr.tr("Edit")
            }

            Option {
                visible: root.video
                key: "sound"
                icon: "volume_up"
                text: Tr.tr("Sound")
            }

            Option {
                visible: root.video
                key: "mic"
                icon: "mic"
                text: Tr.tr("Mic")
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: shutter.implicitHeight

            // The shutter
            StyledRect {
                id: shutter

                anchors.centerIn: parent
                implicitWidth: implicitHeight
                implicitHeight: Tokens.font.icon.large.pointSize * 3
                radius: Tokens.rounding.full
                color: "transparent"
                border.width: 3
                border.color: Colours.palette.m3onSurface

                StyledRect {
                    anchors.centerIn: parent
                    implicitWidth: implicitHeight
                    implicitHeight: parent.height - 12
                    radius: Tokens.rounding.full
                    scale: press.pressed ? 0.88 : 1
                    color: root.video ? Colours.palette.m3error : Colours.palette.m3onSurface

                    StateLayer {
                        id: press

                        color: root.video ? Colours.palette.m3onError : Colours.palette.m3surface
                        onClicked: root.take(root.props.captureMode, Capture.options.target, finder.geometry)
                    }

                    Behavior on scale {
                        Anim {
                            type: Anim.FastSpatial
                        }
                    }
                }
            }

            IconButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                icon: open.showList ? "close" : root.video ? "video_library" : "photo_library"
                type: IconButton.Tonal
                isRound: true
                onClicked: open.showList = !open.showList
            }
        }
    }

    // ---- Recording
    Face {
        id: controls

        shown: root.recording

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            StyledRect {
                id: dot

                Layout.leftMargin: Tokens.padding.small
                implicitWidth: implicitHeight
                implicitHeight: Tokens.font.body.medium.pointSize
                radius: Tokens.rounding.full
                color: Recorder.paused ? Colours.palette.m3outline : Colours.palette.m3error

                SequentialAnimation on opacity {
                    running: root.recording && !Recorder.paused
                    alwaysRunToEnd: true
                    loops: Animation.Infinite

                    Anim {
                        to: 0.2
                        duration: Tokens.anim.durations.extraLarge
                    }
                    Anim {
                        to: 1
                        duration: Tokens.anim.durations.extraLarge
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: {
                        const pad = n => Math.floor(n).toString().padStart(2, "0");
                        const s = Recorder.elapsed;
                        return s >= 3600 ? `${Math.floor(s / 3600)}:${pad(s % 3600 / 60)}:${pad(s % 60)}` : `${pad(s / 60)}:${pad(s % 60)}`;
                    }
                    font: Tokens.font.title.medium
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Recorder.paused ? Tr.trCtx("Paused", "recorder state") : Tr.trCtx("Recording", "recorder state")
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.body.small
                    animate: true
                }
            }

            IconButton {
                icon: Recorder.paused ? "play_arrow" : "pause"
                type: IconButton.Tonal
                isRound: true
                label.animate: true
                onClicked: Recorder.togglePause()
            }

            IconButton {
                icon: "stop"
                isRound: true
                inactiveColour: Colours.palette.m3error
                inactiveOnColour: Colours.palette.m3onError
                onClicked: Recorder.stop()
            }
        }
    }

    Behavior on implicitHeight {
        Anim {}
    }

    // One of the card's three looks, faded between
    component Face: ColumnLayout {
        required property bool shown

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Tokens.padding.medium
        spacing: Tokens.spacing.medium
        enabled: shown
        opacity: shown ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    component Tile: StyledRect {
        id: tile

        required property string mode
        required property string icon
        required property string title
        required property color tileColour
        required property color onTileColour

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: tileLayout.implicitHeight + Tokens.padding.medium * 2
        radius: Tokens.rounding.large
        color: tileColour

        StateLayer {
            color: tile.onTileColour
            onClicked: root.unfold(tile.mode)
        }

        ColumnLayout {
            id: tileLayout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: Tokens.padding.medium
            spacing: Tokens.spacing.medium

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                MaterialIcon {
                    text: tile.icon
                    color: tile.onTileColour
                    fontStyle: Tokens.font.icon.small
                    fill: 1
                }

                StyledText {
                    Layout.fillWidth: true
                    text: tile.title
                    color: tile.onTileColour
                    font: Tokens.font.body.small
                    elide: Text.ElideRight
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.extraSmall

                Repeater {
                    model: [["screen", "monitor"], ["window", "web_asset"], ["region", "screenshot_region"]]

                    IconButton {
                        required property var modelData

                        Layout.fillWidth: true
                        icon: modelData[1]
                        font: Tokens.font.icon.small
                        implicitHeight: 36
                        inactiveColour: Colours.palette.m3surfaceContainer
                        inactiveOnColour: Colours.palette.m3onSurface
                        isRound: true
                        onClicked: root.take(tile.mode, modelData[0], "")
                    }
                }
            }
        }
    }

    component Segments: StyledRect {
        id: segments

        required property string current
        required property var options

        signal picked(value: string)

        implicitHeight: 44
        radius: Tokens.rounding.full
        color: Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)

        RowLayout {
            id: row

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: Tokens.padding.extraSmall
            spacing: 0

            Repeater {
                model: segments.options

                IconTextButton {
                    required property var modelData
                    readonly property bool isCurrent: segments.current === modelData.value

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 36
                    isRound: true
                    horizontalPadding: Tokens.padding.small
                    spacing: Tokens.spacing.extraSmall
                    icon: modelData.icon
                    text: modelData.text
                    inactiveColour: isCurrent ? Colours.palette.m3primary : "transparent"
                    inactiveOnColour: isCurrent ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                    onClicked: segments.picked(modelData.value)
                }
            }
        }
    }

    // A switch for one of Capture's options
    component Option: IconTextButton {
        required property string key

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.preferredHeight: 36
        isRound: true
        horizontalPadding: Tokens.padding.small
        spacing: Tokens.spacing.extraSmall
        inactiveColour: Capture.options[key] ? Colours.palette.m3secondaryContainer : Colours.layer(Colours.palette.m3surfaceContainerHigh, 2)
        inactiveOnColour: Capture.options[key] ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3outline
        onClicked: Capture.options[key] = !Capture.options[key]
    }
}
