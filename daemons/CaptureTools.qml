import QtQuick
import Quickshell
import Caelestia.I18n
import qs.components.misc
import qs.modules.overlays
import qs.services

// The screenshot shortcuts, and the scripts in assets/ that read a region of the screen
Scope {
    id: root

    // Script to hand the capture to, empty for a screenshot
    property string tool
    property bool clipboardOnly

    function open(tool: string, clipboardOnly: bool): void {
        root.tool = tool;
        root.clipboardOnly = clipboardOnly;
        overlay.annotate = !tool && !clipboardOnly;
        // The screen is frozen as the overlay opens, so whatever asked for it gets to close first
        delay.interval = tool ? 400 : 1;
        delay.restart();
    }

    function notify(image: string, title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-a", "caelestia-shell", "-i", image, title, body]);
    }

    Timer {
        id: delay

        onTriggered: overlay.open = true
    }

    CaptureOverlay {
        id: overlay

        onSaved: path => {
            if (root.tool) {
                Quickshell.execDetached(["bash", Quickshell.shellPath(`assets/${root.tool}.sh`), path]);
            } else if (root.clipboardOnly) {
                Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", path]);
                root.notify(path, Tr.tr("Screenshot taken"), Tr.tr("Screenshot copied to clipboard"));
            } else {
                const file = `${Capture.shotsDir}/screenshot_${Qt.formatDateTime(new Date(), "yyyyMMdd_HH-mm-ss")}.png`;
                Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$2")" && cp "$1" "$2"', "sh", path, file]);
                root.notify(path, Tr.tr("Screenshot taken"), Tr.tr("Saved to %1").arg(file));
            }
        }
        onCopied: path => root.notify(path, Tr.tr("Screenshot taken"), Tr.tr("Screenshot copied to clipboard"))
        onFailed: root.notify("dialog-error", Tr.tr("Screenshot failed"), Tr.tr("Could not capture the screen"))
        onUnsupported: root.notify("dialog-error", Tr.tr("Screenshot failed"), Tr.tr("Could not capture the screen"))
    }

    InternalIpc.Handler {
        function open(): void {
            root.open("", false);
        }

        function openClip(): void {
            root.open("", true);
        }

        function ocr(): void {
            root.open("ocr", false);
        }

        function qrscan(): void {
            root.open("qrscan", false);
        }

        target: "picker"
    }

    // The screen is always frozen now, the freeze ones are kept for the keybinds that use them
    Shot {
        name: "screenshot"
    }

    Shot {
        name: "screenshotFreeze"
    }

    Shot {
        name: "screenshotClip"
        clipboardOnly: true
    }

    Shot {
        name: "screenshotFreezeClip"
        clipboardOnly: true
    }

    component Shot: CustomShortcut {
        property bool clipboardOnly

        description: "Take a screenshot of a region"
        onPressed: root.open("", clipboardOnly)
    }
}
