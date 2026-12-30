pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.services
import qs.utils
import qs.modules.bar.popouts.cards

CardColumn {
    id: root

    required property PopoutState popouts

    property string connectingToSsid: ""
    property string view: "wireless" // "wireless" or "ethernet"
    property var passwordNetwork: null
    property bool showPasswordDialog: false
    property bool expanded

    readonly property bool wired: view === "ethernet"
    readonly property int few: 3
    // What all of them take up on top of the few
    readonly property real unfolded: networks.implicitHeight - networks.heightOf(Math.min(networks.count, few))

    // Copies, for a row to still have something to show while it fades out after its network is gone
    readonly property var scanned: wired ? [] : Nmcli.networks.map(n => ({
                ssid: n.ssid,
                bssid: n.bssid,
                strength: n.strength,
                active: n.active,
                isSecure: n.isSecure
            })).sort((a, b) => b.active - a.active || b.strength - a.strength)
    // The same once a scan is all in. It comes in one by one, and those on another access point now would go and come back
    property var found

    function showScanned(): void {
        found = scanned;
    }

    onScannedChanged: found ? Qt.callLater(showScanned) : showScanned()

    Card {
        CardHead {
            icon: root.wired ? "cable" : Nmcli.wifiEnabled ? "wifi" : "wifi_off"
            title: root.wired ? Tr.tr("Ethernet") : Tr.tr("Wireless")
            subtitle: {
                if (root.wired)
                    return Tr.trN("%n device available", "%n devices available", Nmcli.ethernetDevices.length);
                return Tr.trN("%n network available", "%n networks available", root.found.length);
            }

            StyledSwitch {
                Layout.rightMargin: Tokens.padding.extraSmall
                visible: !root.wired
                checked: Nmcli.wifiEnabled
                onToggled: Nmcli.enableWifi(checked)
            }
        }
    }

    Card {
        shown: !root.wired && root.found.length > 0
        spacing: Tokens.spacing.extraSmall

        CardList {
            id: networks

            rows: root.expanded ? most : root.few

            model: ScriptModel {
                objectProp: "ssid"
                values: root.found
            }

            delegate: CardRow {
                id: network

                required property var modelData

                icon: Icons.getNetworkIcon(modelData.strength)
                title: modelData.ssid
                active: modelData.active
                busy: root.connectingToSsid === modelData.ssid
                clickable: !active && !busy && Nmcli.wifiEnabled
                onClicked: {
                    root.connectingToSsid = modelData.ssid;
                    // Without a saved password, ask for it. Once connected, onActiveChanged below takes over
                    NetworkConnection.handleConnect(modelData, null, network => {
                        root.passwordNetwork = network;
                        root.showPasswordDialog = true;
                        root.popouts.currentName = "wirelesspassword";
                    });
                }

                // The lock and the button take turns
                Item {
                    implicitWidth: 40
                    implicitHeight: 40

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "lock"
                        color: Colours.palette.onSurfaceVariant
                        opacity: network.modelData.isSecure && !network.active ? 1 : 0

                        Behavior on opacity {
                            Anim {
                                type: Anim.DefaultEffects
                            }
                        }
                    }

                    RowButton {
                        shown: network.active
                        icon: "link_off"
                        disabled: !Nmcli.wifiEnabled
                        onClicked: Nmcli.disconnectFromNetwork()
                    }
                }
            }
        }

        MoreRow {
            shown: root.found.length > root.few
            expanded: root.expanded
            onClicked: root.expanded = !root.expanded
        }
    }

    Card {
        shown: root.wired

        CardList {
            model: ScriptModel {
                objectProp: "iface"
                values: !root.wired ? [] : Nmcli.ethernetDevices.map(d => ({
                            iface: d.iface,
                            connection: d.connection,
                            connected: d.connected
                        })).sort((a, b) => b.connected - a.connected || a.iface.localeCompare(b.iface)).slice(0, 8)
            }

            delegate: CardRow {
                id: device

                required property var modelData

                icon: "cable"
                title: modelData.iface || Tr.trCtx("Unknown", "unknown network interface")
                active: modelData.connected
                clickable: !active
                onClicked: Nmcli.connectEthernet(modelData.connection || "", modelData.iface || "", () => {})

                RowButton {
                    shown: device.active
                    icon: "link_off"
                    onClicked: Nmcli.disconnectEthernet(device.modelData.connection, () => {})
                }
            }
        }
    }

    CardPair {
        shown: !root.wired

        Card {
            clickable: !Nmcli.scanning && Nmcli.wifiEnabled
            dimmed: !Nmcli.wifiEnabled
            onClicked: Nmcli.rescanWifi()

            CardHead {
                icon: "wifi_find"
                title: Tr.trCtx("Rescan", "button")
                busy: Nmcli.scanning
            }
        }

        Card {
            clickable: true
            onClicked: root.popouts.detachRequested("network")

            CardHead {
                icon: "settings"
                title: Tr.tr("Open settings")
            }
        }
    }

    Connections {
        function onActiveChanged(): void {
            if (Nmcli.active && root.connectingToSsid === Nmcli.active.ssid) {
                root.connectingToSsid = "";
                // It is the first one now
                networks.toTop();
                // Close password dialog if we successfully connected
                if (root.showPasswordDialog && root.passwordNetwork && Nmcli.active.ssid === root.passwordNetwork.ssid) {
                    root.showPasswordDialog = false;
                    root.passwordNetwork = null;
                    if (root.popouts.currentName === "wirelesspassword") {
                        root.popouts.currentName = "network";
                    }
                }
            }
        }

        target: Nmcli
    }

    Connections {
        function onCurrentNameChanged(): void {
            // Clear password network when leaving password dialog
            if (root.popouts.currentName !== "wirelesspassword" && root.showPasswordDialog) {
                root.showPasswordDialog = false;
                root.passwordNetwork = null;
            }
        }

        target: root.popouts
    }
}
