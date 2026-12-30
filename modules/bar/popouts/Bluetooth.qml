pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components.controls
import qs.services
import qs.utils
import qs.modules.bar.popouts.cards

CardColumn {
    id: root

    required property PopoutState popouts

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false

    Card {
        CardHead {
            icon: root.on ? "bluetooth" : "bluetooth_disabled"
            title: Tr.tr("Bluetooth")
            subtitle: {
                const devices = Bluetooth.devices.values;
                // Counts as connected already while it is being paired
                const connected = devices.filter(d => d.connected && !BtPairing.pairing.includes(d.dbusPath));
                const saved = devices.filter(d => d.paired || connected.includes(d)).length;
                // Only the ones a search has just found are known to be in range, a saved one may be switched off
                if (devices.length > saved)
                    return Tr.trN("%n new device nearby", "%n new devices nearby", devices.length - saved);
                if (saved === 0)
                    return Tr.tr("No saved devices");
                if (connected.length > 0)
                    // TRANSLATORS: %n = total saved devices, %1 = how many of them are connected
                    return Tr.trN("%n saved device (%1 connected)", "%n saved devices (%1 connected)", saved).arg(connected.length);
                return Tr.trN("%n saved device", "%n saved devices", saved);
            }

            StyledSwitch {
                Layout.rightMargin: Tokens.padding.extraSmall
                checked: root.on
                onToggled: {
                    if (root.adapter)
                        root.adapter.enabled = checked;
                }
            }
        }
    }

    Card {
        shown: Bluetooth.devices.values.length > 0

        CardList {
            model: ScriptModel {
                objectProp: "address"
                // Copies, for a row to still have something to show while it fades out after its device is gone.
                // Connected/paired devices first, then devices that report their own name, and unnamed ones last
                values: Bluetooth.devices.values.map(d => ({
                            device: d,
                            address: d.address,
                            path: d.dbusPath,
                            name: d.name,
                            named: !!d.deviceName,
                            icon: d.icon,
                            paired: d.paired,
                            state: d.state,
                            battery: d.batteryAvailable ? d.battery : -1
                        })).sort((a, b) => (b.device.connected - a.device.connected) || (b.paired - a.paired) || (b.named - a.named) || a.name.localeCompare(b.name)).slice(0, 5)
            }

            delegate: CardRow {
                id: device

                required property var modelData
                readonly property bool pairing: BtPairing.pairing.includes(modelData.path)
                readonly property bool connecting: pairing || modelData.state === BluetoothDeviceState.Connecting

                icon: Icons.getBluetoothIcon(modelData.icon)
                title: modelData.name
                subtitle: {
                    if (connecting)
                        return pairing && !modelData.paired ? Tr.tr("Pairing...") : Tr.trCtx("Connecting...", "bluetooth device state");
                    return active && modelData.battery >= 0 ? `${Math.round(modelData.battery * 100)}%` : "";
                }
                subtitleColour: active && modelData.battery < 0.2 ? Colours.palette.error : Colours.palette.onSurfaceVariant
                active: modelData.state === BluetoothDeviceState.Connected && !pairing
                busy: connecting || modelData.state === BluetoothDeviceState.Disconnecting
                clickable: connecting || !active && !busy
                onClicked: {
                    // A second click stops it
                    if (connecting)
                        BtPairing.cancel(modelData.device);
                    else if (modelData.paired)
                        modelData.device.connected = true;
                    else {
                        // Less reliable during a search, and it is found by now
                        root.adapter.discovering = false;
                        BtPairing.pair(modelData.device);
                    }
                }

                RowButton {
                    shown: device.active || device.connecting
                    icon: device.active ? "link_off" : "close"
                    onClicked: {
                        if (device.active)
                            device.modelData.device.connected = false;
                        else
                            device.clicked();
                    }
                }

                RowButton {
                    shown: device.modelData.paired
                    icon: "delete"
                    onClicked: device.modelData.device.forget()
                }
            }
        }
    }

    CardPair {
        Card {
            id: discovering

            active: root.adapter?.discovering ?? false
            clickable: root.on
            dimmed: !root.on
            onClicked: root.adapter.discovering = !active

            CardHead {
                icon: "bluetooth_searching"
                title: Tr.trCtx("Discovering", "bluetooth adapter state")
                active: discovering.active
            }
        }

        Card {
            clickable: true
            onClicked: root.popouts.detachRequested("bluetooth")

            CardHead {
                icon: "settings"
                title: Tr.tr("Open settings")
            }
        }
    }
}
