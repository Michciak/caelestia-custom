import QtQuick
import Quickshell.Bluetooth

QtObject {
    property string currentName
    property bool hasCurrent
    // Workspace the layout menu is for
    property string workspace
    // Device whose page the Bluetooth settings open on
    property BluetoothDevice device

    signal detachRequested(mode: string)
}
