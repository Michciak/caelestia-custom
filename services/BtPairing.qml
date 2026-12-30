pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Caelestia
import Caelestia.I18n

// Pairing of Bluetooth devices and what BlueZ wants to know for it, with assets/bluetooth-agent.py on the D-Bus side. It
// runs all the time, as the device can be the one to start. modules/pairing/Pairing.qml shows the questions
Singleton {
    id: root

    // { id, kind, device, name, icon, code, typed, expected } or null. The device is its D-Bus path, and it is expected
    // when the pairing was started from here. The kinds are:
    //   confirm      does the device show the same code
    //   pin, passkey what is the code of the device, the latter being a number
    //   show         nothing, the code has to be typed on the device. So many of its digits are there already
    //   pair         may the device pair, there is no code
    //   connect      may the device connect, as it is not a trusted one
    property var question: null
    property var window: null // The one with the question, for focus grabs to let it through
    property var pairing: [] // Paths of the devices being paired from here, until they are connected as well

    readonly property var stopped: new Set() // Those where it was stopped
    readonly property var wanted: new Set() // The ones being connected to from here
    readonly property var refused: new Map() // When a device last tried to connect after it was not let in

    function pair(device: BluetoothDevice): void {
        const path = device.dbusPath;
        if (pairing.includes(path))
            return;
        stopped.delete(path);
        pairing = [...pairing, path];
        send("pair", {
            device: path
        });
    }

    // Stops pairing with a device, or connecting to it. Quickshell can't, it only disconnects what is already connected
    function cancel(device: BluetoothDevice): void {
        stopped.add(device.dbusPath);
        send("cancel", {
            device: device.dbusPath
        });
    }

    // With true, false, or a code
    function answer(value: var): void {
        const asked = question;
        if (!asked)
            return;
        question = null;
        if (value === false && asked.kind === "connect")
            refused.set(asked.device, Date.now());
        else if (value === false)
            stopped.add(asked.device);
        send("answer", {
            id: asked.id,
            value,
            trust: value === true && asked.kind === "connect" && Bluetooth.devices.values.some(d => d.dbusPath === asked.device && d.paired)
        });
    }

    function send(cmd: string, args: var): void {
        agent.write(JSON.stringify(Object.assign({
            cmd
        }, args)) + "\n");
    }

    function ask(msg: var): void {
        if (msg.kind === "connect") {
            // Connecting to it was asked for here. Otherwise a "no" goes for as long as it keeps trying, at least with its
            // other services, which come one by one
            const allowed = wanted.has(msg.device);
            const again = Date.now() - (refused.get(msg.device) ?? 0) < 30000;
            if (again && !allowed)
                refused.set(msg.device, Date.now());
            if (again || allowed) {
                send("answer", {
                    id: msg.id,
                    value: allowed
                });
                return;
            }
        }
        question = Object.assign(msg, {
            expected: pairing.includes(msg.device)
        });
    }

    function finish(path: string, error: string): void {
        pairing = pairing.filter(p => p !== path);
        if (!error || stopped.has(path))
            return;

        const name = Bluetooth.devices.values.find(d => d.dbusPath === path)?.name || Tr.tr("Unknown device");
        let reason = Tr.tr("Put it in pairing mode and try again");
        if (error === "AuthenticationFailed")
            reason = Tr.tr("Wrong code or not in pairing mode");
        else if (error === "AuthenticationTimeout" || error === "ConnectionAttemptFailed")
            reason = Tr.tr("No answer, is it in pairing mode?");
        Toaster.toast(Tr.tr("Could not pair with %1").arg(name), reason, "bluetooth_disabled", Toast.Error);
    }

    Process {
        id: agent

        running: true
        stdinEnabled: true
        command: ["python3", Quickshell.shellPath("assets/bluetooth-agent.py")]
        stdout: SplitParser {
            onRead: line => {
                const msg = JSON.parse(line);
                if (msg.event === "ask")
                    root.ask(msg);
                else if (msg.event === "paired")
                    root.finish(msg.device, msg.error);
                else if (msg.event === "done" && root.question?.id === msg.id)
                    root.question = null;
            }
        }
        onExited: {
            root.question = null;
            root.pairing = [];
        }
    }

    Instantiator {
        model: Bluetooth.devices

        Connections {
            required property BluetoothDevice modelData

            function onStateChanged(): void {
                if (modelData.state === BluetoothDeviceState.Connecting)
                    root.wanted.add(modelData.dbusPath);
                else if (modelData.state === BluetoothDeviceState.Disconnected)
                    root.wanted.delete(modelData.dbusPath);
            }

            target: modelData
        }
    }
}
