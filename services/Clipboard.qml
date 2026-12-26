pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.services
import qs.utils

// Clipboard history for the launcher (">clip"), read from cliphist, which the Hyprland config already
// feeds. Pins are kept by content rather than by id, since cliphist gives an entry a new id whenever it
// is copied again.
Singleton {
    id: root

    // { id, preview, isImage, info, pinned }, newest first
    property var entries: []
    property list<string> pins: []
    property bool loaded
    // Decoded images, in the runtime dir so they never touch the disk
    readonly property string thumbDir: `${Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"}/caelestia-clip`
    readonly property var terminals: ["foot", "footclient", "kitty", "alacritty", "com.mitchellh.ghostty", "org.wezfurlong.wezterm", "konsole"]

    function reload(): void {
        listProc.running = true;
    }

    function query(text: string): var {
        const words = text.toLowerCase().split(/\s+/).filter(Boolean);
        const found = entries.filter(e => words.every(w => e.preview.toLowerCase().includes(w)));
        const isPinned = e => pins.includes(e.preview);
        return [...found.filter(isPinned), ...found.filter(e => !isPinned(e))].slice(0, 200);
    }

    function copy(entry: var, paste: bool): void {
        copyProc.paste = paste;
        copyProc.exec(["sh", "-c", 'printf "%s\\t" "$1" | cliphist decode | wl-copy', "sh", entry.id]);
    }

    function togglePin(entry: var): void {
        pins = pins.includes(entry.preview) ? pins.filter(p => p !== entry.preview) : [entry.preview, ...pins];
        pinStore.setText(JSON.stringify(pins));
    }

    function remove(entry: var): void {
        entries = entries.filter(e => e.id !== entry.id);
        if (pins.includes(entry.preview))
            togglePin(entry);
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\t%s" "$1" "$2" | cliphist delete', "sh", entry.id, entry.preview]);
    }

    // Presses the paste shortcut in the focused window, once the launcher has given the focus back
    function pasteSoon(): void {
        pasteTimer.restart();
    }

    Timer {
        id: pasteTimer

        interval: 300
        onTriggered: {
            const cls = (Hypr.activeToplevel?.lastIpcObject?.class ?? "").toLowerCase();
            const mods = root.terminals.includes(cls) ? "CTRL SHIFT" : "CTRL";
            Hypr.dispatch(`hl.dsp.send_shortcut({ mods = "${mods}", key = "V" })`);
        }
    }

    Process {
        id: listProc

        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.entries = text.split("\n").filter(Boolean).map(line => {
                    const tab = line.indexOf("\t");
                    const preview = line.slice(tab + 1);
                    const image = preview.match(/^\[\[ binary data (.+?) (png|jpe?g|webp|bmp|gif) (\d+x\d+) \]\]$/);
                    return {
                        id: line.slice(0, tab),
                        preview,
                        isImage: !!image,
                        info: image ? `${image[2].toUpperCase()} · ${image[3]} · ${image[1]}` : ""
                    };
                });
                root.loaded = true;
            }
        }
    }

    Process {
        id: copyProc

        property bool paste

        onExited: code => {
            if (code === 0 && paste)
                root.pasteSoon();
        }
    }

    FileView {
        id: pinStore

        path: `${Paths.state}/clipboard-pins.json`
        printErrors: false
        onLoaded: {
            try {
                const saved = JSON.parse(text());
                root.pins = Array.isArray(saved) ? saved.filter(p => typeof p === "string") : [];
            } catch (e) {
                root.pins = [];
            }
        }
    }
}
