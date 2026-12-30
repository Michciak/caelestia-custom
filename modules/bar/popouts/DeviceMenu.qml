import QtQuick
import Quickshell.Bluetooth
import Caelestia.I18n
import Caelestia.Scheme
import qs.services
import qs.utils
import qs.modules.bar.popouts.cards
import qs.modules.bar.popouts.device

// The menu of a connected Bluetooth device, under its icon in the bar
CardColumn {
    id: root

    required property PopoutState popouts
    required property BluetoothDevice device

    readonly property int link: device?.state ?? BluetoothDeviceState.Disconnected

    Card {
        CardHead {
            icon: Icons.getBluetoothIcon(root.device?.icon ?? "")
            title: root.device?.name ?? ""
            subtitle: {
                if (root.link === BluetoothDeviceState.Connecting)
                    return Tr.trCtx("Connecting...", "bluetooth device state");
                if (root.link === BluetoothDeviceState.Disconnecting)
                    return Tr.trCtx("Disconnecting...", "bluetooth device state");
                if (root.device?.batteryAvailable)
                    // TRANSLATORS: %1 = battery level, already formatted as a percentage
                    return Tr.trCtx("Battery %1", "bluetooth device").arg(Strings.percentOne(root.device.battery));
                return Tr.trCtx("Connected", "bluetooth device state");
            }
            subtitleColour: active && root.device.batteryAvailable && root.device.battery < 0.2 ? Colours.palette.error : Colours.palette.onSurfaceVariant
            active: root.link === BluetoothDeviceState.Connected
            busy: root.link === BluetoothDeviceState.Connecting || root.link === BluetoothDeviceState.Disconnecting
        }
    }

    AudioCards {
        id: audio

        device: root.device
        spacing: root.spacing
    }

    MouseCards {
        id: mouse

        device: root.device
        spacing: root.spacing
    }

    AccessCards {
        shown: !audio.shown && !mouse.shown
        device: root.device
    }

    CardPair {
        Card {
            id: disconnect

            readonly property bool connecting: root.link === BluetoothDeviceState.Connecting

            clickable: connecting || root.link === BluetoothDeviceState.Connected
            dimmed: !clickable
            onClicked: {
                if (connecting)
                    BtPairing.cancel(root.device);
                else
                    root.device.connected = false;
            }

            CardHead {
                icon: disconnect.connecting ? "close" : "link_off"
                title: disconnect.connecting ? Tr.trCtx("Cancel", "button") : Tr.trCtx("Disconnect", "button")
            }
        }

        Card {
            clickable: true
            onClicked: {
                root.popouts.device = root.device;
                root.popouts.detachRequested("bluetooth");
            }

            CardHead {
                icon: "settings"
                title: Tr.tr("Open settings")
            }
        }
    }
}
