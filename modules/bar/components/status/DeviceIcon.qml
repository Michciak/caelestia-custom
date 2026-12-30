import QtQuick
import Quickshell.Bluetooth
import Caelestia.Config
import qs.components
import qs.utils

// A connected Bluetooth device, blinking on its way in and out
MaterialIcon {
    id: root

    required property BluetoothDevice modelData

    animate: true
    text: Icons.getBluetoothIcon(modelData?.icon)
    fill: 1

    SequentialAnimation on opacity {
        running: root.modelData?.state !== BluetoothDeviceState.Connected
        alwaysRunToEnd: true
        loops: Animation.Infinite

        Anim {
            from: 1
            to: 0
            duration: Tokens.anim.durations.large
            easing: Tokens.anim.standardAccel
        }
        Anim {
            from: 0
            to: 1
            duration: Tokens.anim.durations.large
            easing: Tokens.anim.standardDecel
        }
    }
}
