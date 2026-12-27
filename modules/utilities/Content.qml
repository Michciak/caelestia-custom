pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.modules.bar.popouts as BarPopouts
import qs.modules.utilities.cards

Item {
    id: root

    required property var props
    required property ScreenState screenState
    required property BarPopouts.Wrapper popouts
    required property matrix4x4 deformMatrix

    readonly property int enabledCards: (idleInhibit.active ? 1 : 0) + (record.active ? 1 : 0) + (toggles.active ? 1 : 0) + 1
    readonly property real nonAnimHeight: ((idleInhibit.item as IdleInhibit)?.nonAnimHeight ?? 0) + ((record.item as Record)?.nonAnimHeight ?? 0) + ((toggles.item as Toggles)?.implicitHeight ?? 0) + devices.nonAnimHeight + layout.spacing * Math.max(0, enabledCards - 1)

    implicitWidth: layout.implicitWidth
    implicitHeight: layout.implicitHeight

    ColumnLayout {
        id: layout

        anchors.fill: parent
        spacing: Tokens.spacing.medium

        Loader {
            id: idleInhibit

            Layout.fillWidth: true
            active: Config.utilities.cards.keepAwake
            visible: active

            sourceComponent: IdleInhibit {
                objectName: "utilitiesKeepAwake"
                compact: true
            }
        }

        Loader {
            id: record

            Layout.fillWidth: true
            active: Config.utilities.cards.recorder
            visible: active
            z: 1

            sourceComponent: Record {
                objectName: "utilitiesScreenRecorder"

                props: root.props
                screenState: root.screenState
            }
        }

        Loader {
            id: toggles

            Layout.fillWidth: true
            active: Config.utilities.cards.quickToggles
            visible: active

            sourceComponent: Toggles {
                objectName: "utilitiesQuickToggles"

                screenState: root.screenState
                popouts: root.popouts
            }
        }

        // Sound and phone, and the panel of whichever is open under them
        Item {
            id: devices

            readonly property string open: sound.expanded ? "sound" : phone.expanded ? "phone" : ""
            readonly property real openHeight: {
                const panel = open === "sound" ? soundPanel : open === "phone" ? phonePanel : null;
                return panel ? panel.implicitHeight + panel.pad * 2 + layout.spacing : 0;
            }
            readonly property real nonAnimHeight: heads.implicitHeight + openHeight
            // With the gap above it
            property real panelHeight: openHeight

            Layout.fillWidth: true
            implicitHeight: heads.implicitHeight + Math.max(0, panelHeight)

            Behavior on panelHeight {
                Anim {}
            }

            RowLayout {
                id: heads

                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: layout.spacing

                Sound {
                    id: sound

                    objectName: "utilitiesSound"

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    props: root.props
                }

                Phone {
                    id: phone

                    objectName: "utilitiesPhone"

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    props: root.props
                }
            }

            StyledRect {
                anchors.top: heads.bottom
                anchors.topMargin: layout.spacing
                anchors.left: parent.left
                anchors.right: parent.right
                height: Math.max(0, devices.panelHeight - layout.spacing)
                visible: height > 0
                radius: Tokens.rounding.extraLarge
                color: Colours.tPalette.surfaceContainer
                clip: true

                Panel {
                    id: soundPanel

                    card: "sound"
                    // Bare rows, which would run into the corners
                    pad: Tokens.padding.large

                    sourceComponent: SoundPanel {}
                }

                Panel {
                    id: phonePanel

                    card: "phone"

                    sourceComponent: PhonePanel {
                        screenState: root.screenState
                    }
                }
            }
        }
    }

    RecordingDeleteModal {
        props: root.props
        deformMatrix: root.deformMatrix
    }

    component Panel: Loader {
        required property string card
        property real pad: Tokens.padding.medium
        readonly property bool shown: devices.open === card

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: pad
        active: shown || opacity > 0
        enabled: shown
        opacity: shown ? 1 : 0

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }
}
