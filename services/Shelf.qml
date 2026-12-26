pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

// Files parked in the sidebar, to pick up again somewhere else. Only where they are is kept, never a copy.
Singleton {
    id: root

    property list<string> paths: []
    // path -> { size, dir, missing }
    property var info: ({})

    // How many drop areas (components/misc/FileDrop.qml) have a file over them
    property int hovering: 0

    function toUri(path: string): string {
        return `file://${path.split("/").map(encodeURIComponent).join("/")}`;
    }

    function add(urls: var): void {
        const fresh = [...urls].map(u => Paths.toLocalFile(u)).map(p => p.length > 1 && p.endsWith("/") ? p.slice(0, -1) : p).filter(p => p && !paths.includes(p));
        if (fresh.length === 0)
            return;
        paths = [...paths, ...new Set(fresh)];
        save();
        refresh();
    }

    function remove(path: string): void {
        paths = paths.filter(p => p !== path);
        save();
    }

    function clear(): void {
        paths = [];
        save();
    }

    function save(): void {
        const text = JSON.stringify(paths);
        Qt.callLater(() => storage.setText(text));
    }

    function refresh(): void {
        if (paths.length > 0)
            stat.exec(["stat", "-L", "--printf=%s\\t%F\\t%n\\0", "--", ...paths]);
    }

    function sizeText(bytes: real): string {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (bytes >= 1000 && i < units.length - 1) {
            bytes /= 1000;
            i++;
        }
        return `${i > 0 && bytes < 10 ? bytes.toFixed(1) : Math.round(bytes)} ${units[i]}`;
    }

    Process {
        id: stat

        stdout: StdioCollector {
            onStreamFinished: {
                const next = {};
                for (const p of root.paths)
                    next[p] = {
                        size: 0,
                        dir: false,
                        missing: true
                    };
                for (const line of text.split("\0")) {
                    const [size, type, ...name] = line.split("\t");
                    if (name.length > 0)
                        next[name.join("\t")] = {
                            size: Number(size),
                            dir: type === "directory",
                            missing: false
                        };
                }
                root.info = next;
            }
        }
    }

    FileView {
        id: storage

        path: `${Paths.data}/shelf.json`
        printErrors: false
        onLoaded: {
            try {
                root.paths = JSON.parse(text()).filter(p => typeof p === "string");
            } catch (e) {
                console.warn(`Unable to read the shelf: ${e}`);
            }
            root.refresh();
        }
    }
}
