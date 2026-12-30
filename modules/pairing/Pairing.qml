pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.containers
import qs.components.controls
import qs.components.effects
import qs.services
import qs.utils
import qs.modules.bar.popouts.cards

// What there is to answer while a Bluetooth device is being paired, see services/BtPairing.qml. In a window of its own, as
// it has to come up no matter where that was started, which can also be the device
LazyLoader {
    id: root

    readonly property var asked: BtPairing.question
    property var question: null // The last one, still there while the window fades out
    property ShellScreen screen
    property real reveal: asked ? 1 : 0

    onAskedChanged: {
        if (!asked)
            return;
        if (!active)
            screen = Quickshell.screens.find(s => s.name === Hypr.focusedMonitor?.name) ?? Quickshell.screens[0];
        question = asked;
    }

    active: !!question && (!!asked || reveal > 0)

    Behavior on reveal {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    StyledWindow {
        id: win

        readonly property string kind: root.question.kind
        readonly property bool typing: kind === "pin" || kind === "passkey"
        // Out of the blue, it must not take what is being typed or clicked at that moment
        readonly property bool expected: root.question.expected

        function answer(value: var): void {
            // Not before it can be seen
            if (root.reveal === 1)
                BtPairing.answer(value);
        }

        function accept(): void {
            if (typing && field.text)
                answer(field.text);
            else if (!typing && kind !== "show")
                answer(true);
        }

        name: "pairing"
        animType: StyledWindow.NoAnim
        screen: root.screen
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: {
            if (!root.asked)
                return WlrKeyboardFocus.None;
            if (expected)
                return WlrKeyboardFocus.Exclusive;
            return hover.hovered ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None;
        }
        mask: Region {
            item: !root.asked ? null : win.expected ? scrim : panel
        }

        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true

        function takeKeys(): void {
            field.clear();
            (typing ? field : panel).forceActiveFocus();
        }

        onTypingChanged: takeKeys()

        Component.onCompleted: {
            BtPairing.window = win;
            takeKeys();
        }
        Component.onDestruction: BtPairing.window = null

        Rectangle {
            id: scrim

            anchors.fill: parent
            color: Qt.alpha("black", win.expected ? root.reveal * 0.5 : 0)
        }

        Elevation {
            anchors.fill: panel
            radius: panel.radius
            opacity: panel.opacity
            scale: panel.scale
            level: 3
        }

        StyledRect {
            id: panel

            anchors.centerIn: parent
            implicitWidth: cards.implicitWidth + Tokens.padding.large * 2
            implicitHeight: cards.implicitHeight + Tokens.padding.large * 2

            radius: Tokens.rounding.extraLarge
            color: Colours.palette.surface
            opacity: root.reveal
            scale: 0.9 + root.reveal * 0.1

            Keys.onEscapePressed: win.answer(false)
            Keys.onPressed: event => {
                if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && (win.expected || win.typing))
                    win.accept();
            }

            Behavior on implicitHeight {
                Anim {}
            }

            HoverHandler {
                id: hover
            }

            CardColumn {
                id: cards

                anchors.centerIn: parent

                Card {
                    CardHead {
                        icon: Icons.getBluetoothIcon(root.question.icon)
                        title: root.question.name || Tr.tr("Unknown device")
                        subtitle: {
                            switch (win.kind) {
                            case "confirm":
                                return win.expected ? Tr.tr("Does it show this code?") : Tr.tr("Wants to pair. Does it show this code?");
                            case "pin":
                                return Tr.tr("Enter its code, often 0000 or 1234");
                            case "passkey":
                                return Tr.tr("Enter the code it shows");
                            case "show":
                                return Tr.tr("Type this code on it, then press Enter");
                            case "pair":
                                return Tr.tr("Wants to pair with this computer");
                            default:
                                return Tr.tr("Allow it to connect from now on?");
                            }
                        }
                    }

                    RowLayout {
                        readonly property bool shown: !!root.question.code

                        uniformCellSizes: true
                        spacing: Tokens.spacing.extraSmall

                        Repeater {
                            model: 6

                            StyledRect {
                                id: digit

                                required property int index
                                readonly property bool typed: index < (root.question.typed ?? 0)

                                Layout.fillWidth: true
                                implicitHeight: 52
                                radius: Tokens.rounding.medium
                                color: typed ? Colours.palette.primary : Colours.layer(Colours.palette.surfaceContainerHighest, 2)

                                StyledText {
                                    anchors.centerIn: parent
                                    text: root.question.code?.[digit.index] ?? ""
                                    color: digit.typed ? Colours.palette.onPrimary : Colours.palette.onSurface
                                    font: Tokens.font.title.large
                                }
                            }
                        }
                    }

                    StyledRect {
                        readonly property bool shown: win.typing

                        implicitHeight: 44
                        radius: Tokens.rounding.full
                        color: Colours.layer(Colours.palette.surfaceContainerHighest, 2)
                        border.width: field.activeFocus ? 2 : 0
                        border.color: Colours.palette.primary

                        TextFieldBase {
                            id: field

                            anchors.fill: parent
                            enabled: win.typing
                            horizontalAlignment: TextInput.AlignHCenter
                            font: Tokens.font.title.medium
                            validator: RegularExpressionValidator {
                                regularExpression: win.kind === "passkey" ? /\d{0,6}/ : /[!-~]{0,16}/
                            }
                        }
                    }

                    RowLayout {
                        spacing: Tokens.spacing.small

                        TextButton {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: 40
                            isRound: true
                            type: TextButton.Tonal
                            text: win.expected ? Tr.trCtx("Cancel", "button") : Tr.trCtx("Deny", "button")
                            onClicked: win.answer(false)
                        }

                        TextButton {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: 40
                            isRound: true
                            visible: win.kind !== "show"
                            disabled: win.typing && !field.text
                            text: win.kind === "connect" ? Tr.trCtx("Allow", "button") : Tr.trCtx("Pair", "button")
                            onClicked: win.accept()
                        }
                    }
                }
            }
        }
    }
}
