pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Tiling layout picked for single workspaces. The picks are kept in the runtime dir, so they
// outlive a shell restart but not a reboot.
Singleton {
    id: root

    // `rects` are the windows of the preview, [x, y, width, height] in 0-1, the main one first.
    // The first variant stands for the layout itself
    readonly property list<var> layouts: {
        const flipX = rects => rects.map(([x, y, w, h]) => [1 - x - w, y, w, h]);
        const flipY = rects => rects.map(([x, y, w, h]) => [x, 1 - y - h, w, h]);
        const turn = rects => rects.map(([x, y, w, h]) => [y, x, h, w]);

        const master = [[0, 0, 0.58, 1], [0.58, 0, 0.42, 0.5], [0.58, 0.5, 0.42, 0.5]];
        const columns = [[0, 0, 0.44, 1], [0.44, 0, 0.44, 1], [0.88, 0, 0.44, 1]];

        const orientation = (value, rects) => ({
                    opts: `orientation = "${value}"`,
                    rects
                });
        const direction = (value, rects) => ({
                    opts: `direction = "${value}"`,
                    rects
                });

        return [
            {
                name: "dwindle",
                variants: [
                    {
                        opts: "",
                        rects: [[0, 0, 0.5, 1], [0.5, 0, 0.5, 0.5], [0.5, 0.5, 0.25, 0.5], [0.75, 0.5, 0.25, 0.5]]
                    }
                ]
            },
            {
                name: "master",
                variants: [orientation("left", master), orientation("right", flipX(master)), orientation("top", turn(master)), orientation("bottom", flipY(turn(master))), orientation("center", [[0.27, 0, 0.46, 1], [0, 0, 0.27, 1], [0.73, 0, 0.27, 1]])]
            },
            {
                name: "scrolling",
                variants: [direction("right", columns), direction("left", flipX(columns)), direction("down", turn(columns)), direction("up", flipY(turn(columns)))]
            },
            {
                name: "monocle",
                variants: [
                    {
                        opts: "",
                        rects: [[0, 0, 1, 1]]
                    }
                ]
            }
        ];
    }

    // Workspace number -> [layout index, variant index]. The default, [0, 0], is not stored
    property var picks: ({})

    function pickFor(ws: string): var {
        return picks[ws] ?? [0, 0];
    }

    function isCustom(ws: string): bool {
        return ws in picks;
    }

    function rectsFor(ws: string): var {
        const [layout, variant] = pickFor(ws);
        return layouts[layout].variants[variant].rects;
    }

    function set(ws: string, layout: int, variant: int): void {
        if (!isValid(ws, [layout, variant]))
            return;

        const next = Object.assign({}, picks);
        if (layout === 0 && variant === 0)
            delete next[ws];
        else
            next[ws] = [layout, variant];
        picks = next;

        apply([[ws, [layout, variant]]]);
        storage.setText(JSON.stringify(next));
    }

    function isValid(ws: string, pick: var): bool {
        return /^[1-9][0-9]*$/.test(ws) && Array.isArray(pick) && !!layouts[pick[0]]?.variants[pick[1]];
    }

    function apply(entries: var): void {
        const rules = entries.map(([ws, [layout, variant]]) => {
            const l = layouts[layout];
            return `eval hl.workspace_rule({ workspace = "${ws}", layout = "${l.name}", layout_opts = { ${l.variants[variant].opts} } })`;
        });
        if (rules.length > 0)
            Hypr.extras.batchMessage(rules);
    }

    // Reloading the Hyprland config drops the rules
    Connections {
        function onConfigReloaded(): void {
            root.apply(Object.entries(root.picks));
        }

        target: Hypr
    }

    FileView {
        id: storage

        path: `${Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"}/caelestia-ws-layouts.json`
        printErrors: false
        onLoaded: {
            try {
                const entries = Object.entries(JSON.parse(text())).filter(([ws, pick]) => root.isValid(ws, pick));
                root.picks = entries.reduce((acc, [ws, pick]) => {
                    acc[ws] = pick;
                    return acc;
                }, {});
                root.apply(entries);
            } catch (e) {
                console.warn("Unable to load the workspace layouts:", e);
            }
        }
    }
}
