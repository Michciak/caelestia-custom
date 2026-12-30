import QtQuick
import Quickshell.Bluetooth
import Caelestia.I18n
import qs.modules.bar.popouts.cards

// What a device may do by itself, for the ones there is nothing else to set
CardPair {
    id: root

    required property BluetoothDevice device

    ToggleCard {
        icon: "autorenew"
        title: Tr.tr("Auto-connect")
        active: root.device?.trusted ?? false
        onClicked: root.device.trusted = !active
    }

    ToggleCard {
        icon: "wb_sunny"
        title: Tr.tr("Wake laptop")
        active: root.device?.wakeAllowed ?? false
        onClicked: root.device.wakeAllowed = !active
    }
}
