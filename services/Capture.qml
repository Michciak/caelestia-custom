pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.utils

// Options for the capture card, and the start of a screenshot or recording (assets/capture.sh).
// Whether something is being recorded is up to Recorder.
Singleton {
    id: root

    readonly property alias options: options
    readonly property string shotsDir: Quickshell.env("CAELESTIA_SCREENSHOTS_DIR") || `${Paths.pictures}/Screenshots`

    // geometry: "X,Y WxH" for a window that is already chosen, "" to pick one on the screen
    function take(mode: string, target: string, geometry: string): void {
        const flag = on => on ? "1" : "";
        const env = {
            MODE: mode,
            TARGET: target,
            GEOMETRY: geometry,
            POINTER: flag(options.pointer),
            SOUND: flag(options.sound),
            MIC: flag(options.mic),
            EDIT: flag(options.edit),
            DELAY: options.delay ? "3" : "0",
            SHOTS: shotsDir,
            ACCENT: Colours.palette.m3primary.toString().slice(-6)
        };
        const command = ["env", ...Object.entries(env).map(([k, v]) => `${k}=${v}`), "bash", Quickshell.shellPath("assets/capture.sh")];

        if (mode === "video")
            Recorder.startWith(command);
        else
            Quickshell.execDetached(command);
    }

    FileView {
        path: `${Paths.state}/capture.json`
        printErrors: false
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: options

            property string target: "region"
            property bool pointer: false
            property bool sound: true
            property bool mic: false
            property bool delay: false
            property bool edit: true
        }
    }
}
