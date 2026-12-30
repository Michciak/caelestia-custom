pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.utils

// Settings of single mice, over the ones the Hyprland config has for all of them. They go by the name Hyprland gives a
// mouse, so they are there again when it comes back
Singleton {
    id: root

    readonly property list<string> keys: ["sensitivity", "scroll_factor", "accel_profile", "natural_scroll"]

    property list<string> mice // The ones connected now
    property var config: ({}) // What the config says
    property var own: ({}) // Of each mouse, what is different from that

    // A device can be several mice to Hyprland, each with something added to its name
    function namesOf(device: string): var {
        const id = device.toLowerCase().replace(/[ \n,]/g, "-");
        return id ? mice.filter(m => m === id || m.startsWith(`${id}-`)) : [];
    }

    function get(mouse: string, key: string): var {
        return own[mouse]?.[key] ?? config[key];
    }

    function set(mouse: string, key: string, value: var): void {
        const settings = Object.assign({}, own[mouse]);
        if (value === config[key])
            delete settings[key];
        else
            settings[key] = value;

        const next = Object.assign({}, own);
        if (Object.keys(settings).length > 0)
            next[mouse] = settings;
        else
            delete next[mouse];
        own = next;

        changed.mice.add(mouse);
        if (!changed.running)
            changed.start();
        save.restart();
    }

    function apply(mouse: string): void {
        const lua = value => typeof value === "string" ? Hypr.luaString(value) : String(value);
        // All of them, for the ones that are back to what the config says
        const fields = keys.filter(k => get(mouse, k) !== undefined).map(k => `${k} = ${lua(get(mouse, k))}`);
        Hypr.extras.message(`eval hl.device({ name = ${lua(mouse)}, ${fields.join(", ")} })`);
    }

    function refresh(): void {
        Hypr.extras.batchRequest(["j/devices", ...keys.map(k => `j/getoption input:${k}`)], (devices, ...options) => {
            mice = devices.mice.map(m => m.name);
            config = options.reduce((acc, o, i) => {
                // Only the acceleration can be left empty, which means adaptive
                acc[keys[i]] = o.float ?? o.bool ?? (o.str === "[[EMPTY]]" ? "adaptive" : o.str);
                return acc;
            }, {});
        });
    }

    // Loading the config again drops them
    Connections {
        function onConfigReloaded(): void {
            root.refresh();
            Object.keys(root.own).forEach(root.apply);
        }

        target: Hypr
    }

    // While a slider is dragged, not for every pixel of it
    Timer {
        id: changed

        readonly property var mice: new Set()

        interval: 50
        onTriggered: {
            mice.forEach(root.apply);
            mice.clear();
        }
    }

    Timer {
        id: save

        interval: 500
        onTriggered: storage.setText(JSON.stringify(root.own, null, 4))
    }

    FileView {
        id: storage

        path: `${Paths.state}/pointers.json`
        printErrors: false
        onLoaded: {
            try {
                root.own = JSON.parse(text());
                Object.keys(root.own).forEach(root.apply);
            } catch (e) {
                console.warn("Unable to load the settings of the mice:", e);
            }
        }
    }

    Component.onCompleted: refresh()
}
