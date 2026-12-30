pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Caelestia.Config
import Caelestia.I18n
import Caelestia.State
import qs.services
import qs.utils

// Four power modes made of the three profiles power-profiles-daemon has: energy saving and quiet share its power saver.
// The profile decides which mode is on, so when something else changes it, like game-performance, the mode follows.
Singleton {
    id: root

    readonly property int energySaving: 0
    readonly property int quiet: 1
    readonly property int balanced: 2
    readonly property int performance: 3

    readonly property int mode: {
        if (PowerProfiles.profile === PowerProfile.PowerSaver)
            return store.quiet ? quiet : energySaving;
        return PowerProfiles.profile === PowerProfile.Performance ? performance : balanced;
    }

    // `options` are set over the ones in the Hyprland config
    readonly property list<var> modes: [
        {
            id: "energySaving",
            profile: PowerProfile.PowerSaver,
            icon: "energy_savings_leaf",
            name: Tr.trCtx("Energy saving", "power mode"),
            description: Tr.tr("60 Hz, effects and key light off"),
            options: {
                "animations:enabled": false,
                "decoration:blur:enabled": false,
                "decoration:shadow:enabled": false
            }
        },
        {
            id: "quiet",
            profile: PowerProfile.PowerSaver,
            icon: "mode_fan_off",
            name: Tr.trCtx("Quiet", "power mode"),
            description: Tr.tr("Cooler, no CPU boost or blur"),
            options: {
                "decoration:blur:enabled": false,
                "decoration:shadow:enabled": false
            }
        },
        {
            id: "balanced",
            profile: PowerProfile.Balanced,
            icon: "balance",
            name: Tr.trCtx("Balanced", "power mode"),
            description: Tr.tr("Boost when needed, all effects"),
            options: {}
        },
        {
            id: "performance",
            profile: PowerProfile.Performance,
            icon: "rocket_launch",
            name: Tr.trCtx("Performance", "power mode"),
            description: Tr.tr("Full power with game mode"),
            options: {}
        }
    ]

    // The options in force now
    readonly property var options: RuntimeState.gameMode ? GlobalConfig.utilities.gameMode.options : modes[mode].options
    readonly property bool blur: !!(options["decoration:blur:enabled"] ?? true)

    property bool loaded
    // Until the daemon has answered, the profile reads as balanced
    readonly property bool ready: loaded && PowerProfiles.hasPerformanceProfile

    function setMode(newMode: int): void {
        const profile = modes[newMode].profile;
        if (profile === PowerProfile.PowerSaver)
            store.quiet = newMode === quiet;
        PowerProfiles.profile = profile;
    }

    function enter(): void {
        if (!ready)
            return;

        RuntimeState.gameMode = mode === performance;
        syncKeyLight();
        Qt.callLater(apply);
    }

    // The part of the mode that is up to Hyprland: its options, the refresh rate of the laptop's own screen and windows
    // that are not see-through while there is no blur, as the wallpaper would show through them sharply.
    // What was there before is kept in the Lua state of the config, and put back from there. Loading the config again
    // would do that as well, but it also resets the columns of the scrolling layout
    function apply(): void {
        if (!ready)
            return;

        const lua = value => typeof value === "string" ? Hypr.luaString(value) : String(value);
        const wanted = Object.entries(options).map(([key, value]) => `[${lua(key.replace(/:/g, "."))}] = ${lua(value)}`);

        Hypr.extras.message(`eval local wanted, slow = { ${wanted.join(", ")} }, ${mode === energySaving}
            caelestia_own = caelestia_own or { options = {}, rates = {} }
            local own = caelestia_own

            for _, m in ipairs(hl.get_monitors()) do
                if m.name:find("^eDP") then
                    local rate = own.rates[m.name] or m.refresh_rate
                    own.rates[m.name] = slow and rate or nil
                    for _, mode in ipairs(slow and m.available_modes or {}) do
                        if mode.width == m.width and mode.height == m.height and mode.refresh_rate > 59 then
                            rate = math.min(rate, mode.refresh_rate)
                        end
                    end
                    if math.abs(rate - m.refresh_rate) > 1 then
                        hl.monitor({
                            output = m.name,
                            mode = ("%dx%d@%.2f"):format(m.width, m.height, rate),
                            position = ("%dx%d"):format(m.x, m.y),
                            scale = m.scale,
                            transform = m.transform,
                            cm = m.cm
                        })
                    end
                end
            end

            local set = {}
            for key, value in pairs(own.options) do
                if wanted[key] == nil then
                    set[key] = value
                    own.options[key] = nil
                end
            end
            for key, value in pairs(wanted) do
                if own.options[key] == nil then own.options[key] = hl.get_config(key) end
                set[key] = value
            end
            hl.config(set)
            hl.window_rule({ name = "caelestia-no-blur", match = { class = ".*" }, opaque = true, enabled = ${!blur} })`);
    }

    // The keyboard light goes off once when energy saving starts, so its key can turn it on again, and back to what it
    // was afterwards. The file with that level is only there in between
    function syncKeyLight(): void {
        const off = 'test -e "$1" || { level=$(brightnessctl -d "$0" get) && brightnessctl -qd "$0" set 0 && echo "$level" > "$1"; }';
        const back = 'test -e "$1" || exit; test "$(brightnessctl -d "$0" get)" != 0 || brightnessctl -qd "$0" set "$(cat "$1")"; rm "$1"';
        Quickshell.execDetached(["sh", "-c", mode === energySaving ? off : back, "*::kbd_backlight", `${Paths.state}/key-light`]);
    }

    onReadyChanged: Qt.callLater(enter)
    onModeChanged: Qt.callLater(enter)

    Connections {
        function onGameModeChanged(): void {
            Qt.callLater(root.apply);
        }

        target: RuntimeState
    }

    // Loading the config again drops everything set here
    Connections {
        function onConfigReloaded(): void {
            Qt.callLater(root.apply);
        }

        target: Hypr
    }

    FileView {
        path: `${Paths.state}/power-mode.json`
        printErrors: false
        onLoaded: root.loaded = true
        onLoadFailed: root.loaded = true
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: store

            // Which of the two power saver is
            property bool quiet: false
        }
    }

    InternalIpc.Handler {
        function get(): string {
            return root.modes[root.mode].id;
        }

        function set(id: string): void {
            const index = root.modes.findIndex(m => m.id === id);
            if (index >= 0)
                root.setMode(index);
        }

        target: "powerMode"
    }
}
