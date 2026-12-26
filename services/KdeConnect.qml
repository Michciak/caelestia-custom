pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.I18n

// Phones over KDE Connect. assets/kdeconnect-bridge.py does the D-Bus side and runs for as long as
// something holds a reference (components/misc/Ref.qml).
Singleton {
    id: root

    property int refCount: 0

    // Whether kdeconnectd is installed, and whether it is running
    property bool installed
    property bool available
    // { id, name, type, paired, pairState, key, battery, charging }, the ones in reach
    property var devices: []
    // Serials adb sees, for mirroring with scrcpy
    property bool canMirror
    property var adbDevices: []
    // Device whose storage is being opened
    property string browsing

    readonly property int pairRequested: 1
    readonly property int pairRequestedByPeer: 2

    signal shared(device: string)
    signal failed(device: string, message: string)

    function send(cmd: string, device: string, extra: var): void {
        if (bridge.running)
            bridge.write(JSON.stringify(Object.assign({
                cmd,
                device
            }, extra ?? {})) + "\n");
    }

    function share(device: string, urls: var): void {
        const list = urls.map(u => u.toString()).filter(Boolean);
        if (list.length > 0)
            send("share", device, {
                urls: list
            });
    }

    function pickAndShare(device: string): void {
        picker.device = device;
        picker.running = true;
    }

    function browse(device: string): void {
        browsing = device;
        send("browse", device);
    }

    function refresh(): void {
        send("refresh", "");
        probe.running = true;
    }

    function startDaemon(): void {
        // As a unit of its own, so it outlives restarts of the shell
        Quickshell.execDetached(["systemd-run", "--user", "--unit=caelestia-kdeconnect", "--collect", "--quiet", "kdeconnectd"]);
    }

    function mirror(): void {
        if (adbDevices.length > 0)
            Quickshell.execDetached(["scrcpy", "-s", adbDevices[0]]);
    }

    onRefCountChanged: {
        if (refCount > 0)
            probe.running = true;
    }

    Process {
        id: probe

        // The daemon has no fixed place across distributions, so it is looked for by its service file too
        command: ["sh", "-c", "{ command -v kdeconnectd || ls /usr/lib/kdeconnectd; } >/dev/null 2>&1 && echo kdeconnect; command -v scrcpy >/dev/null && command -v adb >/dev/null && echo scrcpy && adb devices | awk '$2 == \"device\" { print \"adb \" $1 }'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                root.installed = lines.includes("kdeconnect");
                root.canMirror = lines.includes("scrcpy");
                root.adbDevices = lines.filter(l => l.startsWith("adb ")).map(l => l.slice(4));
            }
        }
    }

    Process {
        id: bridge

        running: root.refCount > 0
        stdinEnabled: true
        command: ["python3", Quickshell.shellPath("assets/kdeconnect-bridge.py")]
        stdout: SplitParser {
            onRead: line => {
                let msg;
                try {
                    msg = JSON.parse(line);
                } catch (e) {
                    return;
                }

                if (msg.event === "devices") {
                    root.available = msg.available;
                    root.devices = msg.devices;
                } else if (msg.event === "shared") {
                    root.shared(msg.device);
                } else if (msg.event === "mounted") {
                    root.browsing = "";
                    Quickshell.execDetached([...GlobalConfig.general.apps.explorer, msg.path]);
                } else if (msg.event === "error") {
                    root.browsing = "";
                    root.failed(msg.device, msg.message);
                    Toaster.toast(Tr.tr("Phone"), msg.message, "smartphone", Toast.Error);
                }
            }
        }
        onExited: {
            root.available = false;
            root.devices = [];
            root.browsing = "";
        }
    }

    Process {
        id: picker

        property string device

        command: ["zenity", "--file-selection", "--multiple", "--separator=\n"]
        stdout: StdioCollector {
            onStreamFinished: root.share(picker.device, text.split("\n").filter(Boolean).map(p => `file://${p.split("/").map(encodeURIComponent).join("/")}`))
        }
    }
}
