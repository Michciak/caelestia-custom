pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    title: qsTr("HyprMod")

    // HyprMod installation status
    property bool hyprModInstalled: false
    property bool hyprModConfigExists: false
    property string hyprModVersion: "—"

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // Check if hyprmod binary exists and get version
        Process {
            running: true
            command: ["sh", "-c", "which hyprmod 2>/dev/null && hyprmod --version 2>/dev/null | head -1 || echo 'not-found'"]
            stdout: StdioCollector {
                onStreamFinished: {
                    root.hyprModInstalled = text.trim() !== "not-found" && text.trim().length > 0
                    root.hyprModVersion = text.trim().length > 0 ? text.trim() : "—"
                    root.hyprModConfigExists = false
                }
            }
        }

        // Check if config file exists
        Process {
            running: true
            command: ["test", "-f", homeDir + "/.config/hypr/hyprland-gui.conf"]
            onExited: {
                root.hyprModConfigExists = exitCode === 0
            }
        }

        // Hero / Launch section
        ConnectedRect {
            Layout.fillWidth: true
            first: true
            last: !root.hyprModInstalled
            implicitHeight: hero.implicitHeight + Tokens.padding.extraLarge * 2

            ColumnLayout {
                id: hero
                anchors.centerIn: parent
                width: parent.width - Tokens.padding.largeIncreased * 2
                spacing: Tokens.spacing.large

                // Icon
                MaterialIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.hyprModInstalled ? "settings_applications" : "download"
                    color: root.hyprModInstalled
                        ? Colours.palette.m3primary
                        : Colours.palette.m3outlineVariant
                    fontStyle: Tokens.font.icon.builders.extraLarge.weight(Font.Medium).build()
                }

                // Title + Status
                ColumnLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Tokens.spacing.extraSmall

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: "HyprMod"
                        font: Tokens.font.headline.builders.large.width(110).build()
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.hyprModInstalled ? root.hyprModVersion : "Not installed"
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.label.medium
                    }
                }

                // Launch button
                ConnectedRect {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: launchBtn.implicitWidth + launchBtn.anchors.margins * 2
                    first: true
                    last: true
                    implicitHeight: launchBtn.implicitHeight + launchBtn.anchors.margins * 2
                    visible: root.hyprModInstalled

                    MouseArea {
                        id: launchBtn
                        anchors.fill: parent
                        anchors.margins: Tokens.padding.medium
                        onClicked: Quickshell.execDetached({
                            command: ["hyprmod"]
                        });

                        cursorShape: Qt.PointingHandCursor

                        StyledRect {
                            anchors.fill: parent
                            color: Colours.palette.m3secondaryContainer
                            topLeftRadius: Tokens.rounding.medium
                            topRightRadius: Tokens.rounding.medium
                            bottomLeftRadius: Tokens.rounding.medium
                            bottomRightRadius: Tokens.rounding.medium
                        }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: Tokens.spacing.small

                            MaterialIcon {
                                text: "open_in_new"
                                color: Colours.palette.m3onSecondaryContainer
                                fontStyle: Tokens.font.icon.builders.medium.weight(Font.Medium).build()
                            }

                            StyledText {
                                text: "Launch HyprMod"
                                color: Colours.palette.m3onSecondaryContainer
                                font: Tokens.font.body.medium
                            }
                        }
                    }
                }

                // Install link
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    visible: !root.hyprModInstalled
                    text: 'Install via AUR: <b>paru -S hyprmod</b>'
                    color: Colours.palette.m3primary
                    font: Tokens.font.label.large
                    textFormat: Text.RichText
                    wrapMode: Text.WordWrap
                }
            }
        }

        // Config section
        SectionHeader {
            visible: root.hyprModConfigExists
            text: qsTr("Configuration")
        }

        InfoRow {
            visible: root.hyprModConfigExists
            first: root.hyprModConfigExists
            label: qsTr("Config file")
            value: "~/.config/hypr/hyprland-gui.conf"
        }

        InfoRow {
            visible: root.hyprModConfigExists
            last: root.hyprModConfigExists
            label: qsTr("Status")
            value: qsTr("Active (source in hyprland.lua)")
        }

        // Features section
        SectionHeader {
            text: qsTr("Features")
        }

        InfoRow {
            first: true
            label: qsTr("Monitor layout editor")
            value: qsTr("Drag & drop monitors, VRR, HDR")
        }

        InfoRow {
            label: qsTr("Bezier curve editor")
            value: qsTr("Live animation preview")
        }

        InfoRow {
            label: qsTr("Keybind editor")
            value: qsTr("Interactive key capture")
        }

        InfoRow {
            label: qsTr("Window/Workspace rules")
            value: qsTr("Live preview, profiles")
        }

        InfoRow {
            label: qsTr("Profiles")
            value: qsTr("Save, name, share configs")
        }

        InfoRow {
            last: true
            label: qsTr("Config format")
            value: qsTr("Separate hyprland-gui.conf (non-destructive)")
        }

        // Integration section
        SectionHeader {
            text: qsTr("Integration with Caelestia")
        }

        ConnectedRect {
            Layout.fillWidth: true
            first: true
            last: true
            implicitHeight: integration.implicitHeight + Tokens.padding.large * 2

            ColumnLayout {
                id: integration
                anchors.centerIn: parent
                width: parent.width - Tokens.padding.largeIncreased * 2
                spacing: Tokens.spacing.medium

                StyledText {
                    Layout.fillWidth: true
                    text: qsTr(
                        "HyprMod writes to <b>hyprland-gui.conf</b> instead of your main config. " +
                        "To activate its settings, add this line to your <b>hyprland.lua</b>:"
                    )
                    font: Tokens.font.body.small
                    wrapMode: Text.WordWrap
                    color: Colours.palette.m3onSurfaceVariant
                    textFormat: Text.RichText
                }

                StyledText {
                    Layout.fillWidth: true
                    text: '<b>source "~/.config/hypr/hyprland-gui.conf"</b>'
                    font: Tokens.font.body.medium
                    color: Colours.palette.m3onSurface
                    textFormat: Text.RichText
                }
            }
        }

        // CLI commands section
        SectionHeader {
            text: qsTr("Profile Commands")
        }

        InfoRow {
            first: true
            label: qsTr("List profiles")
            value: "hyprmod profile list"
        }

        InfoRow {
            label: qsTr("Apply profile")
            value: "hyprmod profile apply <name>"
        }

        InfoRow {
            label: qsTr("Next profile")
            value: "hyprmod profile next"
        }

        InfoRow {
            last: true
            label: qsTr("Previous profile")
            value: "hyprmod profile previous"
        }
    }
}
