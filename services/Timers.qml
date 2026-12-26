pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.I18n
import Caelestia.State
import qs.utils

// Timer, stopwatch and focus rounds. All three can run at once, and are kept as points in time rather than
// counted down, so they carry on through a restart of the shell.
Singleton {
    id: root

    readonly property alias data: store
    // Something is on show that counts tenths rather than seconds
    property int refCount: 0
    property bool ready
    property real now: Date.now()

    // ---- Timer. In ms, as everything below
    readonly property bool timerRunning: store.timerEnds > 0
    readonly property bool timerIdle: !timerRunning && store.timerLeft <= 0
    readonly property real timerLeft: timerRunning ? Math.max(0, store.timerEnds - now) : timerIdle ? store.timerMinutes * 60000 : store.timerLeft
    readonly property real timerTotal: timerIdle ? store.timerMinutes * 60000 : store.timerTotal

    // ---- Stopwatch
    readonly property bool watchRunning: store.watchStart > 0
    readonly property real watchTime: store.watchSpent + (watchRunning ? Math.max(0, now - store.watchStart) : 0)

    // ---- Focus
    readonly property int focusRounds: 4
    readonly property bool focusRunning: store.focusEnds > 0
    readonly property bool focusIdle: !focusRunning && store.focusLeft <= 0
    readonly property real focusTotal: phaseLength(store.focusPhase)
    readonly property real focusLeft: focusRunning ? Math.max(0, store.focusEnds - now) : focusIdle ? focusTotal : store.focusLeft

    // What the bar shows, "" for nothing. The one ending first, the stopwatch if there is no other
    readonly property string barText: {
        const ends = [];
        if (timerRunning)
            ends.push(timerLeft);
        if (focusRunning)
            ends.push(focusLeft);
        if (ends.length > 0)
            return format(Math.min(...ends), true);
        return watchRunning ? format(watchTime, false) : "";
    }
    readonly property string barMode: timerRunning && (!focusRunning || timerLeft <= focusLeft) ? "timer" : focusRunning ? "focus" : "watch"

    // left: counting down, where 0:00 is the end rather than the last second
    function format(ms: real, left: bool): string {
        const s = left ? Math.ceil(ms / 1000) : Math.floor(ms / 1000);
        const pad = n => Math.floor(n).toString().padStart(2, "0");
        return s >= 3600 ? `${Math.floor(s / 3600)}:${pad(s % 3600 / 60)}:${pad(s % 60)}` : `${pad(s / 60)}:${pad(s % 60)}`;
    }

    function phaseLength(phase: string): real {
        return (phase === "work" ? store.focusWork : phase === "break" ? store.focusBreak : store.focusBreak * 3) * 60000;
    }

    function toggleTimer(): void {
        now = Date.now();
        if (timerRunning) {
            store.timerLeft = timerLeft;
            store.timerEnds = 0;
        } else {
            if (timerIdle)
                store.timerTotal = store.timerMinutes * 60000;
            store.timerEnds = now + timerLeft;
        }
    }

    function resetTimer(): void {
        store.timerEnds = 0;
        store.timerLeft = 0;
    }

    // Sets the length while idle, otherwise gives the running one more (or less) time
    function addMinutes(minutes: int): void {
        if (timerIdle) {
            store.timerMinutes = Math.max(1, Math.min(600, store.timerMinutes + minutes));
            return;
        }
        store.timerTotal += minutes * 60000;
        if (timerRunning)
            store.timerEnds += minutes * 60000;
        else
            store.timerLeft += minutes * 60000;
    }

    function startTimer(minutes: int): void {
        resetTimer();
        store.timerMinutes = Math.max(1, Math.min(600, minutes));
        toggleTimer();
    }

    function toggleWatch(): void {
        now = Date.now();
        if (watchRunning) {
            store.watchSpent = watchTime;
            store.watchStart = 0;
        } else {
            store.watchStart = now;
        }
    }

    function resetWatch(): void {
        store.watchStart = 0;
        store.watchSpent = 0;
        store.laps = [];
    }

    function lap(): void {
        now = Date.now();
        store.laps = [...store.laps, watchTime];
    }

    function toggleFocus(): void {
        now = Date.now();
        if (focusRunning) {
            store.focusLeft = focusLeft;
            store.focusEnds = 0;
        } else {
            store.focusEnds = now + focusLeft;
        }
        updateDnd();
    }

    function resetFocus(): void {
        store.focusEnds = 0;
        store.focusLeft = 0;
        store.focusPhase = "work";
        store.focusRound = 1;
        updateDnd();
    }

    function setFocusLengths(work: int, rest: int): void {
        resetFocus();
        store.focusWork = work;
        store.focusBreak = rest;
    }

    // On to the next phase, keeping it running if it was
    function nextPhase(): void {
        const running = focusRunning;
        const phase = store.focusPhase;
        if (phase === "long") {
            // All rounds done
            resetFocus();
            return;
        }
        if (phase === "work") {
            store.focusPhase = store.focusRound >= focusRounds ? "long" : "break";
        } else {
            store.focusPhase = "work";
            store.focusRound++;
        }
        now = Date.now();
        store.focusLeft = 0;
        store.focusEnds = running ? now + phaseLength(store.focusPhase) : 0;
        updateDnd();
    }

    // Do not disturb while working. Only switched off again if it was this that switched it on
    function updateDnd(): void {
        const wanted = focusRunning && store.focusPhase === "work" && store.focusDnd;
        if (!wanted) {
            dndDelay.stop();
            if (store.dndHeld) {
                store.dndHeld = false;
                PersistentState.doNotDisturb = false;
            }
        } else if (!PersistentState.doNotDisturb) {
            dndDelay.restart();
        }
    }

    function alert(title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-a", Tr.tr("Timer"), "-i", "alarm-symbolic", title, body]);
        Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"]);
    }

    function tick(): void {
        now = Date.now();
        if (timerRunning && now >= store.timerEnds) {
            const minutes = Math.round(store.timerTotal / 60000);
            resetTimer();
            alert(Tr.tr("Time is up"), Tr.trN("%n minute", "%n minutes", minutes));
        }
        if (focusRunning && now >= store.focusEnds) {
            const phase = store.focusPhase;
            nextPhase();
            if (phase === "work")
                alert(Tr.tr("Time for a break"), Tr.trN("%n minute", "%n minutes", phaseLength(store.focusPhase) / 60000));
            else if (phase === "break")
                alert(Tr.tr("Back to work"), Tr.tr("Round %1 of %2").arg(store.focusRound).arg(focusRounds));
            else
                alert(Tr.tr("All rounds done"), Tr.tr("Well done"));
        }
    }

    // Late enough for the notification of the round starting to still be shown
    Timer {
        id: dndDelay

        interval: 2000
        onTriggered: {
            store.dndHeld = true;
            PersistentState.doNotDisturb = true;
        }
    }

    Timer {
        interval: root.refCount > 0 ? 100 : 500
        running: root.ready && (root.timerRunning || root.watchRunning || root.focusRunning)
        repeat: true
        triggeredOnStart: true
        onTriggered: root.tick()
    }

    FileView {
        id: file

        // Several values change at once, and writing after each has an earlier write read back over the later ones
        function save(): void {
            writeAdapter();
        }

        path: `${Paths.state}/timers.json`
        printErrors: false
        onLoaded: root.ready = true
        onLoadFailed: root.ready = true
        onAdapterUpdated: Qt.callLater(file.save)

        JsonAdapter {
            id: store

            property string mode: "timer"

            property int timerMinutes: 10
            property real timerEnds: 0
            property real timerLeft: 0
            property real timerTotal: 0

            property real watchStart: 0
            property real watchSpent: 0
            property var laps: []

            property string focusPhase: "work" // work, break or long
            property int focusRound: 1
            property real focusEnds: 0
            property real focusLeft: 0
            property int focusWork: 25
            property int focusBreak: 5
            property bool focusDnd: true
            property bool dndHeld: false
        }
    }
}
