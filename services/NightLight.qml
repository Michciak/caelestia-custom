pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.I18n
import qs.utils
import "NightLightSchedule.js" as Schedule

Singleton {
    id: root

    readonly property int normalTemperature: 6500
    property int nightTemperature: 4000
    property bool scheduleEnabled: false
    property string startTime: "21:00"
    property string endTime: "07:00"
    property double overrideUntil: 0
    property bool overrideActive: false
    property bool loaded: false
    property int temperature: normalTemperature
    property bool available: false
    readonly property bool active: available && temperature < normalTemperature
    readonly property bool busy: setter.running
    property bool manualRequest: false

    function save(): void {
        if (loaded)
            storage.setText(JSON.stringify({
                scheduleEnabled, startTime, endTime, nightTemperature,
                overrideUntil, overrideActive
            }, null, 4) + "\n");
    }

    function setScheduleEnabled(value: bool): void {
        scheduleEnabled = value;
        overrideUntil = 0;
        save();
        applySchedule();
    }

    function setTime(start: bool, value: string): void {
        if (!Schedule.validTime(value) || value === (start ? endTime : startTime))
            return;
        if (start)
            startTime = value;
        else
            endTime = value;
        overrideUntil = 0;
        save();
        applySchedule();
    }

    function setNightTemperature(value: int): void {
        if (value < 2000 || value > 6000)
            return;
        nightTemperature = value;
        save();
        if (scheduleEnabled)
            applySchedule();
        else if (active)
            setTemperature(value, true);
    }

    function refresh(): void {
        if (!reader.running && !setter.running)
            reader.running = true;
    }

    function setTemperature(value: int, manual: bool): void {
        if (!available || setter.running || temperature === value)
            return;
        manualRequest = manual;
        setter.command = ["hyprctl", "hyprsunset", "temperature", String(value)];
        setter.running = true;
    }

    function applySchedule(): void {
        if (!loaded || !scheduleEnabled || !available || setter.running)
            return;
        const now = new Date();
        const state = Schedule.state(now, startTime, endTime);
        const desired = overrideUntil > now.getTime() ? overrideActive : state.active;
        setTemperature(desired ? nightTemperature : normalTemperature, false);
    }

    function toggle(): void {
        if (setter.running)
            return;
        if (!available) {
            Toaster.toast(Tr.tr("Night Light unavailable"), Tr.tr("Install hyprsunset and start it with hyprsunset --temperature 6500."), "nightlight");
            refresh();
            return;
        }
        if (scheduleEnabled) {
            overrideActive = !active;
            overrideUntil = Schedule.state(new Date(), startTime, endTime).nextTransition;
            save();
        }
        setTemperature(active ? normalTemperature : nightTemperature, true);
    }

    FileView {
        id: storage
        path: `${Paths.config}/night-light.json`
        printErrors: false
        onLoaded: {
            try {
                const data = JSON.parse(text());
                root.scheduleEnabled = data.scheduleEnabled === true;
                if (Schedule.validTime(data.startTime) && Schedule.validTime(data.endTime) && data.startTime !== data.endTime) {
                    root.startTime = data.startTime;
                    root.endTime = data.endTime;
                }
                if (Number.isInteger(data.nightTemperature) && data.nightTemperature >= 2000 && data.nightTemperature <= 6000)
                    root.nightTemperature = data.nightTemperature;
                root.overrideUntil = typeof data.overrideUntil === "number" && isFinite(data.overrideUntil) ? data.overrideUntil : 0;
                root.overrideActive = data.overrideActive === true;
            } catch (error) {
                console.warn("Could not load Night Light settings:", error);
            }
            root.loaded = true;
            root.applySchedule();
        }
        onLoadFailed: error => {
            root.loaded = true;
            if (error === FileViewError.FileNotFound)
                root.save();
            root.applySchedule();
        }
    }

    Process {
        id: reader
        command: ["hyprctl", "hyprsunset", "temperature"]
        stdout: StdioCollector { id: temperatureOutput }
        onExited: (code, status) => {
            const output = temperatureOutput.text.trim();
            const valid = code === 0 && /^\d+$/.test(output) && Number(output) >= 1000 && Number(output) <= 20000;
            root.available = valid;
            if (valid) {
                root.temperature = Number(output);
                root.applySchedule();
            }
        }
    }

    Process {
        id: setter
        stdout: StdioCollector { id: setterOutput }
        onExited: (code, status) => {
            if (code !== 0 || setterOutput.text.trim() !== "ok") {
                if (root.manualRequest)
                    Toaster.toast(Tr.tr("Night Light failed"), Tr.tr("Could not change colour temperature. Check that hyprsunset is running."), "nightlight");
                // The next timer tick retries; avoid an immediate failure loop.
                return;
            }
            root.refresh();
        }
    }

    // Also catches schedule transitions after suspend, clock changes, or daemon restarts.
    Timer {
        // Often only until hyprsunset is up
        interval: root.available ? 30000 : 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
