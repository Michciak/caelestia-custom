import QtQuick
import Quickshell.Bluetooth
import Caelestia.I18n
import qs.services
import qs.modules.bar.popouts.cards

// How a mouse moves and scrolls (services/Pointers.qml)
SmoothColumn {
    id: root

    required property BluetoothDevice device
    readonly property var names: Pointers.namesOf(device?.deviceName ?? "")
    property bool shown: names.length > 0

    function get(key: string): var {
        return Pointers.get(names[0] ?? "", key);
    }

    function set(key: string, value: var): void {
        names.forEach(name => Pointers.set(name, key, value));
    }

    Component.onCompleted: Pointers.refresh()

    Card {
        CardSlider {
            label: Tr.tr("Pointer speed")
            value: 1 + (root.get("sensitivity") ?? 0)
            normal: 1 + (Pointers.config.sensitivity ?? 0)
            from: 0.2
            to: 2
            step: 0.05
            onMoved: value => root.set("sensitivity", value - 1)
        }

        CardSlider {
            label: Tr.tr("Scroll speed")
            value: root.get("scroll_factor") ?? 1
            normal: Pointers.config.scroll_factor ?? 1
            from: 0.2
            to: 2
            step: 0.05
            onMoved: value => root.set("scroll_factor", value)
        }
    }

    CardPair {
        ToggleCard {
            icon: "speed"
            // TRANSLATORS: whether the pointer goes further when the mouse is moved faster
            title: Tr.trCtx("Acceleration", "mouse setting")
            active: root.get("accel_profile") !== "flat"
            onClicked: root.set("accel_profile", active ? "flat" : Pointers.config.accel_profile === "flat" ? "adaptive" : Pointers.config.accel_profile)
        }

        ToggleCard {
            icon: "swap_vert"
            title: Tr.tr("Natural scroll")
            active: !!root.get("natural_scroll")
            onClicked: root.set("natural_scroll", !active)
        }
    }
}
