pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Caelestia.Config
import qs.components

Item {
    id: root

    required property color colour

    // Address of the connected device whose icon is at y, or none for the Bluetooth icon
    function deviceAt(y: real): string {
        for (let i = devices.count - 1; i >= 0; i--) {
            const icon = devices.itemAt(i) as DeviceIcon;
            if (icon && y >= icon.y - layout.spacing / 2)
                return icon.modelData?.address ?? "";
        }
        return "";
    }

    // The Bluetooth icon when the device has none any more
    function iconOf(address: string): Item {
        for (let i = 0; i < devices.count; i++) {
            const icon = devices.itemAt(i) as DeviceIcon;
            if (icon?.modelData?.address === address)
                return icon;
        }
        return bluetoothIcon;
    }

    implicitWidth: layout.implicitWidth
    implicitHeight: layout.implicitHeight

    Behavior on implicitHeight {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    ColumnLayout {
        id: layout

        spacing: Tokens.spacing.medium / 2

        // Bluetooth icon
        MaterialIcon {
            id: bluetoothIcon

            animate: true
            text: {
                if (!Bluetooth.defaultAdapter?.enabled)
                    return "bluetooth_disabled";
                if (Bluetooth.devices.values.some(d => d.connected))
                    return "bluetooth_connected";
                return "bluetooth";
            }
            color: root.colour
        }

        // Connected bluetooth devices
        Repeater {
            id: devices

            model: ScriptModel {
                values: Bluetooth.devices.values.filter(d => d.state !== BluetoothDeviceState.Disconnected)
            }

            DeviceIcon {
                color: root.colour
            }
        }
    }
}
