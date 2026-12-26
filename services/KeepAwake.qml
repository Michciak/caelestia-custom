pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.State

// The three states of keep awake: off, no sleep (it still locks) and no sleep or lock.
//
// The strongest one is RuntimeState.inhibitIdle, the plain switch upstream has, so the Wayland inhibitor
// in daemons/IdleInhibit.qml and anything else using that switch go on working. A Wayland inhibitor can't
// let the lock through while holding off sleep, so the middle state is applied in daemons/IdleMonitors.qml.
Singleton {
    id: root

    readonly property int off: 0
    readonly property int preventSleepMode: 1
    readonly property int preventLockAndSleepMode: 2

    property alias mode: props.mode
    readonly property alias enabledSince: props.enabledSince
    readonly property bool active: mode > off
    readonly property bool preventSleep: mode >= preventSleepMode
    readonly property bool preventLock: mode >= preventLockAndSleepMode

    function setMode(newMode: int): void {
        props.mode = Math.max(off, Math.min(preventLockAndSleepMode, newMode));
    }

    function cycle(): void {
        setMode((mode + 1) % 3);
    }

    onModeChanged: {
        if (props.mode > off)
            props.enabledSince = new Date();
        RuntimeState.inhibitIdle = props.mode === preventLockAndSleepMode;
    }

    Component.onCompleted: {
        if (RuntimeState.inhibitIdle)
            props.mode = preventLockAndSleepMode;
    }

    PersistentProperties {
        id: props

        property int mode: 0
        property date enabledSince

        reloadableId: "keepAwake"
    }

    // The plain switch was flipped from somewhere else
    Connections {
        function onInhibitIdleChanged(): void {
            if (RuntimeState.inhibitIdle)
                props.mode = root.preventLockAndSleepMode;
            else if (props.mode === root.preventLockAndSleepMode)
                props.mode = root.off;
        }

        target: RuntimeState
    }

    // The lid is logind's business, which no idle inhibitor reaches. `cat` holds the lock until its stdin
    // closes, so it goes with this process however the shell ends
    Process {
        running: root.active
        stdinEnabled: true
        command: ["systemd-inhibit", "--what=handle-lid-switch", "--who=Caelestia", "--why=Keep awake is on", "--mode=block", "cat"]
    }
}
