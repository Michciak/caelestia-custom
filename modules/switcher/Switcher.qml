pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components.misc
import qs.services

// Alt+Tab: a row of windows with a live picture of each, the last used first. Tab moves the pick for as
// long as Alt is held, and letting go switches to it. The keybinds are made in services/Hypr.qml.
Scope {
    id: root

    // Addresses of the last focused windows, most recent first
    property var recent: []
    property bool open
    // A quick tap only means the last window, so nothing is drawn until Alt has been held for a moment
    property bool shown
    property string monitorName
    property int index

    readonly property var windows: {
        const all = Hypr.toplevels.values.filter(t => !Hypr.isToplevelIgnored(t));
        const rank = t => {
            const i = recent.indexOf(t.address);
            return i >= 0 ? i : 1000 + (t.lastIpcObject?.focusHistoryID ?? 999);
        };
        return all.sort((a, b) => rank(a) - rank(b));
    }

    function noteActive(): void {
        const address = Hypr.activeToplevel?.address ?? "";
        if (address)
            recent = [address, ...recent.filter(a => a !== address)].slice(0, 32);
    }

    function step(delta: int): void {
        const count = windows.length;
        if (count === 0)
            return;

        if (!open) {
            noteActive();
            monitorName = Hypr.focusedMonitor?.name ?? "";
            // From the focused window, or from before the first if none is focused
            index = Hypr.activeToplevel || delta < 0 ? 0 : -1;
            open = true;
            showTimer.restart();
        }

        index = ((index + delta) % count + count) % count;
    }

    function pick(place: int): void {
        index = place;
        commit();
    }

    function commit(): void {
        if (!open)
            return;
        const address = windows[index]?.address ?? "";
        cancel();
        Hypr.focusWindow(address);
    }

    function cancel(): void {
        showTimer.stop();
        open = false;
        shown = false;
    }

    // A window closed while picking
    onWindowsChanged: {
        if (open)
            index = Math.max(0, Math.min(index, windows.length - 1));
    }

    Component.onCompleted: noteActive()

    Connections {
        function onActiveToplevelChanged(): void {
            if (!root.open)
                root.noteActive();
        }

        target: Hypr
    }

    Timer {
        id: showTimer

        interval: 120
        onTriggered: root.shown = true
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "windowSwitcher"
        description: "Next window"
        onPressed: root.step(1)
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "windowSwitcherPrev"
        description: "Previous window"
        onPressed: root.step(-1)
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "windowSwitcherRelease"
        description: "Switch to the picked window"
        onPressed: root.commit()
        onReleased: root.commit()
    }

    Variants {
        model: Screens.screens

        SwitcherWindow {
            required property ShellScreen modelData

            screen: modelData
            switcher: root
        }
    }
}
