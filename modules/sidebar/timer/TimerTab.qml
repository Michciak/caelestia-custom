pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.containers
import qs.components.controls
import qs.components.misc
import qs.services

Item {
    id: root

    readonly property string mode: Timers.data.mode
    readonly property bool running: mode === "timer" ? Timers.timerRunning : mode === "watch" ? Timers.watchRunning : Timers.focusRunning

    Ref {
        service: Timers
    }

    StyledFlickable {
        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        contentHeight: layout.implicitHeight
        clip: true

        ColumnLayout {
            id: layout

            width: parent.width
            spacing: Tokens.spacing.large

            StyledRect {
                Layout.fillWidth: true
                implicitHeight: modes.implicitHeight + Tokens.padding.extraSmall
                radius: Tokens.rounding.full
                color: Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)

                RowLayout {
                    id: modes

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: Tokens.padding.extraSmall / 2
                    spacing: 0

                    Repeater {
                        model: [["timer", Tr.tr("Timer"), Timers.timerRunning], ["watch", Tr.tr("Stopwatch"), Timers.watchRunning], ["focus", Tr.tr("Focus"), Timers.focusRunning]]

                        TextButton {
                            required property var modelData
                            readonly property bool current: root.mode === modelData[0]

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            isRound: true
                            // Marks the ones running out of sight
                            text: modelData[2] && !current ? `${modelData[1]} •` : modelData[1]
                            inactiveColour: current ? Colours.palette.m3primary : "transparent"
                            inactiveOnColour: current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                            onClicked: Timers.data.mode = modelData[0]
                        }
                    }
                }
            }

            CircularProgress {
                Layout.alignment: Qt.AlignHCenter
                implicitSize: 200
                strokeWidth: 12
                fgColour: root.mode === "focus" && Timers.data.focusPhase !== "work" ? Colours.palette.m3tertiary : Colours.palette.m3primary
                // Once around a minute for the stopwatch
                value: root.mode === "timer" ? Timers.timerLeft / Timers.timerTotal : root.mode === "focus" ? Timers.focusLeft / Timers.focusTotal : (Timers.watchTime % 60000) / 60000

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 0

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.mode === "timer" ? Timers.format(Timers.timerLeft, true) : root.mode === "focus" ? Timers.format(Timers.focusLeft, true) : Timers.format(Timers.watchTime, false)
                        font: Tokens.font.headline.large
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: {
                            if (root.mode === "watch")
                                return `.${Math.floor(Timers.watchTime % 1000 / 100)}`;
                            if (root.mode === "timer")
                                return Timers.timerRunning ? Tr.tr("of %1").arg(Timers.format(Timers.timerTotal, true)) : Timers.timerIdle ? Tr.tr("Ready") : Tr.tr("Paused");
                            const phase = Timers.data.focusPhase;
                            return phase === "work" ? Tr.tr("Round %1 of %2").arg(Timers.data.focusRound).arg(Timers.focusRounds) : phase === "break" ? Tr.tr("Break") : Tr.tr("Long break");
                        }
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.small
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Tokens.spacing.medium

                IconButton {
                    icon: root.mode === "timer" && Timers.timerIdle ? "remove" : "replay"
                    type: IconButton.Tonal
                    isRound: true
                    onClicked: {
                        if (root.mode === "watch")
                            Timers.resetWatch();
                        else if (root.mode === "focus")
                            Timers.resetFocus();
                        else if (Timers.timerIdle)
                            Timers.addMinutes(-1);
                        else
                            Timers.resetTimer();
                    }
                }

                IconButton {
                    icon: root.running ? "pause" : "play_arrow"
                    isRound: true
                    font: Tokens.font.icon.large
                    padding: Tokens.padding.medium
                    label.animate: true
                    onClicked: root.mode === "timer" ? Timers.toggleTimer() : root.mode === "watch" ? Timers.toggleWatch() : Timers.toggleFocus()
                }

                IconButton {
                    icon: root.mode === "timer" ? "add" : root.mode === "watch" ? "flag" : "skip_next"
                    type: IconButton.Tonal
                    isRound: true
                    disabled: root.mode === "watch" && !Timers.watchRunning
                    onClicked: root.mode === "timer" ? Timers.addMinutes(1) : root.mode === "watch" ? Timers.lap() : Timers.nextPhase()
                }
            }

            // Lengths to choose from
            RowLayout {
                Layout.fillWidth: true
                visible: root.mode === "timer" && Timers.timerIdle
                spacing: Tokens.spacing.extraSmall

                Repeater {
                    model: [1, 5, 10, 15, 30, 60]

                    Choice {
                        required property int modelData

                        text: modelData
                        current: Timers.data.timerMinutes === modelData
                        onClicked: Timers.data.timerMinutes = modelData
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: root.mode === "focus"
                spacing: Tokens.spacing.small

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.extraSmall

                    Repeater {
                        // Minutes of work and of break. Picking one starts over, so not while under way
                        model: Timers.focusIdle ? [[25, 5], [45, 10], [60, 15]] : []

                        Choice {
                            required property var modelData

                            text: `${modelData[0]} / ${modelData[1]}`
                            current: Timers.data.focusWork === modelData[0]
                            onClicked: Timers.setFocusLengths(modelData[0], modelData[1])
                        }
                    }
                }

                IconTextButton {
                    Layout.fillWidth: true
                    icon: Timers.data.focusDnd ? "notifications_off" : "notifications"
                    text: Timers.data.focusDnd ? Tr.tr("Quiet while working") : Tr.tr("Notifications stay on")
                    isRound: true
                    inactiveColour: Timers.data.focusDnd ? Colours.palette.m3secondaryContainer : Colours.layer(Colours.palette.m3surfaceContainerHigh, 2)
                    inactiveOnColour: Timers.data.focusDnd ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
                    onClicked: {
                        Timers.data.focusDnd = !Timers.data.focusDnd;
                        Timers.updateDnd();
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: root.mode === "watch"
                spacing: Tokens.spacing.extraSmall

                Repeater {
                    // Newest first
                    model: Timers.data.laps.map((at, i, all) => [i + 1, at - (all[i - 1] ?? 0), at]).reverse()

                    RowLayout {
                        id: lap

                        required property var modelData

                        Layout.fillWidth: true

                        StyledText {
                            Layout.fillWidth: true
                            text: Tr.tr("Lap %1").arg(lap.modelData[0])
                            color: Colours.palette.m3onSurfaceVariant
                        }

                        StyledText {
                            text: Timers.format(lap.modelData[1], false)
                        }

                        StyledText {
                            Layout.preferredWidth: 80
                            horizontalAlignment: Text.AlignRight
                            text: Timers.format(lap.modelData[2], false)
                            color: Colours.palette.m3outline
                        }
                    }
                }
            }
        }
    }

    component Choice: TextButton {
        property bool current

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        isRound: true
        horizontalPadding: Tokens.padding.extraSmall
        inactiveColour: current ? Colours.palette.m3secondaryContainer : Colours.layer(Colours.palette.m3surfaceContainerHigh, 2)
        inactiveOnColour: current ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurfaceVariant
    }
}
