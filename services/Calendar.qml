pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.I18n

// Events from the iCal links in ~/.config/caelestia/calendar.json (read-only),
// fetched by assets/calendar-sync.py, plus reminder notifications.
Singleton {
    id: root

    property var events: []
    property var calendars: []
    property var errors: []
    property var settings: ({
            refreshMinutes: 15,
            defaultReminderMinutes: 10,
            allDayReminderTime: "09:00",
            reminders: true
        })
    property bool loaded: false
    readonly property bool syncing: syncProc.running
    property double lastSync: 0

    // Map "y-m-d" -> array of events touching that day; rebuilt when events change
    readonly property var byDay: {
        const map = {};
        for (const ev of events) {
            const s = new Date(ev.start);
            // All-day/multi-day: DTEND is exclusive, so stop just before it
            const e = new Date(Math.max(ev.end - 1, ev.start));
            const d = new Date(s.getFullYear(), s.getMonth(), s.getDate());
            const last = new Date(e.getFullYear(), e.getMonth(), e.getDate());
            for (let i = 0; d <= last && i < 366; i++) {
                const k = dayKey(d);
                (map[k] = map[k] || []).push(ev);
                d.setDate(d.getDate() + 1);
            }
        }
        return map;
    }

    property var _fired: ({})

    function dayKey(d: date): string {
        return `${d.getFullYear()}-${d.getMonth()}-${d.getDate()}`;
    }

    function eventsOn(d: date): var {
        return byDay[dayKey(d)] ?? [];
    }

    // Up to `max` distinct calendar colours with events on the day (for the dots)
    function coloursOn(d: date, max: int): var {
        const out = [];
        for (const ev of eventsOn(d)) {
            if (!out.includes(ev.colour))
                out.push(ev.colour);
            if (out.length >= max)
                break;
        }
        return out;
    }

    // Open the top dashboard on a tab (Calendar by default) from the bar; it closes
    // a few seconds after the cursor moves elsewhere (see drawers/Interactions.qml)
    function openDashboard(tab: string): void {
        const state = ShellState.forActive();
        if (!state)
            return;
        state.dashboardTabRequest = tab || "calendar";
        state.dashboardAutoClose = true;
        state.dashboard = true;
    }

    function sync(): void {
        if (!syncProc.running)
            syncProc.running = true;
    }

    function pad(n: int): string {
        return n < 10 ? `0${n}` : `${n}`;
    }

    function timeRange(ev: var): string {
        if (ev.allDay)
            return Tr.tr("All day");
        const s = new Date(ev.start);
        const e = new Date(ev.end);
        const sameDay = s.toDateString() === e.toDateString();
        const st = `${pad(s.getHours())}:${pad(s.getMinutes())}`;
        if (ev.end <= ev.start)
            return st;
        const et = `${pad(e.getHours())}:${pad(e.getMinutes())}`;
        return sameDay ? `${st} – ${et}` : `${st} – ${e.getDate()}.${pad(e.getMonth() + 1)} ${et}`;
    }

    function checkReminders(): void {
        if (!settings.reminders)
            return;

        const now = Date.now();
        const [h, m] = String(settings.allDayReminderTime).split(":").map(x => parseInt(x) || 0);

        for (const ev of events) {
            if (ev.end < now - 86400000 || ev.start > now + 8 * 86400000)
                continue;

            let fireTimes;
            if (ev.allDay) {
                const s = new Date(ev.start);
                fireTimes = [new Date(s.getFullYear(), s.getMonth(), s.getDate(), h, m).getTime()];
            } else {
                const mins = ev.alarms.length > 0 ? ev.alarms : [settings.defaultReminderMinutes];
                fireTimes = mins.map(x => ev.start - x * 60000);
            }

            for (const t of fireTimes) {
                // Only fire reminders that came due in the last 2 minutes, once
                const key = `${ev.uid}|${ev.start}|${t}`;
                if (t <= now && now - t < 120000 && !_fired[key]) {
                    _fired[key] = true;
                    notify(ev);
                }
            }
        }
    }

    function notify(ev: var): void {
        let body = timeRange(ev);
        if (!ev.allDay) {
            const mins = Math.round((ev.start - Date.now()) / 60000);
            if (mins > 0)
                body = Tr.tr("In %1 min · %2").arg(mins).arg(body);
            else if (mins === 0)
                body = Tr.tr("Now · %1").arg(body);
        }
        if (ev.location)
            body += `\n${ev.location}`;

        Quickshell.execDetached(["notify-send", "-a", "Calendar", "-i", "x-office-calendar", "-c", "calendar", ev.title, body]);
    }

    Component.onCompleted: sync()

    // qs -c caelestia ipc call calendar open|sync|events
    InternalIpc.Handler {
        function open(): void {
            root.openDashboard("calendar");
        }

        function sync(): void {
            root.sync();
        }

        function events(): string {
            return JSON.stringify(root.events.length);
        }

        target: "calendar"
    }

    Process {
        id: syncProc

        command: ["python3", "-I", `${Quickshell.shellDir}/assets/calendar-sync.py`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    root.events = data.events ?? [];
                    root.calendars = data.calendars ?? [];
                    root.errors = data.errors ?? [];
                    if (data.settings)
                        root.settings = data.settings;
                    root.loaded = true;
                    root.lastSync = Date.now();
                    if (root.errors.length > 0)
                        console.warn("Calendar sync errors:", root.errors.join("; "));
                    root.checkReminders();
                } catch (e) {
                    console.warn("Calendar sync: bad output", e);
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim())
                    console.warn("Calendar sync:", text.trim());
            }
        }
    }

    Timer {
        interval: Math.max(1, root.settings.refreshMinutes) * 60000
        running: true
        repeat: true
        onTriggered: root.sync()
    }

    Timer {
        interval: 30000
        running: root.loaded
        repeat: true
        onTriggered: root.checkReminders()
    }
}
