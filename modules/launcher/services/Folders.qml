pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.Models
import qs.utils

// Launcher folders: every directory in ~/.config/caelestia/folders is a folder.
// Its content is whatever is inside it (.desktop files, scripts, links, files),
// plus, optionally, apps picked by the rules in its folder.json:
//   icon         Material Symbols name
//   categories   desktop categories to include, e.g. ["Game"]
//   apps         extra desktop ids to include
//   exclude      desktop ids to leave out
//   view         "list" (default) or "covers"
//   order        folders are sorted by this, then by name
//   hideFromApps leave these apps out of the main list
Singleton {
    id: root

    readonly property string dir: `${Paths.config}/folders`
    readonly property var list: [...variants.instances].sort((a, b) => a.order - b.order || a.name.localeCompare(b.name))
    readonly property var hiddenIds: list.filter(f => f.hideFromApps).reduce((ids, f) => [...ids, ...f.items.map(i => i.entry?.id)], []).filter(id => id)

    // Steam app id or desktop id -> cover image. Own covers: ~/.config/caelestia/covers/<desktop id>.png|jpg
    property var covers: ({})

    function get(name: string): var {
        return list.find(f => f.name.toLowerCase() === name.toLowerCase()) ?? null;
    }

    // Folders whose name starts with what was typed
    function search(text: string): var {
        const t = text.trim().toLowerCase();
        return t.length < 2 ? [] : list.filter(f => f.name.toLowerCase().startsWith(t));
    }

    function launch(item: var): void {
        if (item.entry)
            Apps.launch(item.entry);
        else if (item.path.endsWith(".desktop"))
            Quickshell.execDetached(["gio", "launch", item.path]);
        else
            // Run scripts and programs, open everything else with its default app
            Quickshell.execDetached(["bash", "-c", `
                if [[ -f $1 && -x $1 ]]; then
                    IFS= LC_ALL=C read -r -N 4 magic < <(tr -d '\\0' < "$1")
                    if [[ $magic == '#!'* || $magic == $'\\x7fELF' ]]; then
                        cd "$HOME" && exec "$1"
                    fi
                fi
                exec xdg-open "$1"`, "folder-item", item.path]);
    }

    function coverFor(entry: DesktopEntry): string {
        const id = entry.command.join(" ").match(/steam:\/\/rungameid\/(\d+)/)?.[1];
        return covers[entry.id] || (id && covers[id]) || "";
    }

    function refreshCovers(): void {
        coverProc.running = true;
    }

    Component.onCompleted: refreshCovers()

    Connections {
        function onValuesChanged(): void {
            root.refreshCovers();
        }

        target: DesktopEntries.applications
    }

    Process {
        id: coverProc

        // Portrait art only; the full cover sorts before the capsule, so it wins below
        command: ["find", `${Paths.home}/.steam/root/appcache/librarycache/`, `${Paths.config}/covers/`, "-path", `${Paths.config}/covers/*`, "-o", "-name", "library_600x900.jpg", "-o", "-name", "library_capsule.jpg", "-o", "-name", "*_library_600x900.jpg"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};
                for (const path of text.trim().split("\n")) {
                    const own = `${Paths.config}/covers/`;
                    if (path.startsWith(own)) {
                        const name = path.slice(own.length).replace(/^\/+/, "").replace(/\.(png|jpe?g)$/, "");
                        if (name)
                            found[name] = path;
                        continue;
                    }
                    const id = path.match(/librarycache\/+(\d+)[\/_]/)?.[1];
                    if (id && (!found[id] || path.endsWith("600x900.jpg")))
                        found[id] = path;
                }
                root.covers = found;
            }
        }
    }

    FileSystemModel {
        id: dirs

        path: root.dir
        filter: FileSystemModel.Dirs
    }

    Variants {
        id: variants

        model: dirs.entries

        Folder {}
    }

    component Folder: Scope {
        id: folder

        required property FileSystemEntry modelData

        readonly property bool isFolder: true
        readonly property string path: modelData.path
        readonly property string name: modelData.name

        property var config: ({})
        readonly property string icon: config.icon ?? "folder"
        readonly property bool covers: config.view === "covers"
        readonly property real order: config.order ?? 0
        readonly property bool hideFromApps: config.hideFromApps ?? false
        readonly property string summary: items.map(i => i.name).join(", ")

        readonly property var items: {
            const apps = DesktopEntries.applications.values.filter(a => !Strings.testRegexList(GlobalConfig.launcher.hiddenApps, a.id));
            const exclude = config.exclude ?? [];
            const categories = config.categories ?? [];
            const ids = config.apps ?? [];

            const out = [];
            const seen = new Set();
            const addApp = a => {
                if (seen.has(a.id) || exclude.includes(a.id))
                    return;
                seen.add(a.id);
                out.push({
                    key: a.id,
                    name: a.name,
                    comment: a.comment || a.genericName || a.name,
                    icon: a.icon,
                    cover: root.coverFor(a),
                    path: "",
                    entry: a
                });
            };

            for (const file of files.instances) {
                const app = file.appId ? apps.find(a => a.id === file.appId) : null;
                if (app)
                    addApp(app);
                else
                    out.push(file.item);
            }
            for (const a of apps)
                if (ids.includes(a.id) || a.categories.some(c => categories.includes(c)))
                    addApp(a);

            return out.sort((a, b) => a.name.localeCompare(b.name));
        }

        FileSystemModel {
            id: content

            path: folder.path
        }

        FileView {
            path: content.entries.find(e => e.name === "folder.json")?.path ?? ""
            watchChanges: true
            printErrors: false
            onFileChanged: reload()
            onPathChanged: {
                if (!path)
                    folder.config = {};
            }
            onLoaded: {
                try {
                    folder.config = JSON.parse(text());
                } catch (e) {
                    console.warn(`Launcher folder "${folder.name}": folder.json is not valid JSON:`, e.message);
                }
            }
        }

        Variants {
            id: files

            model: content.entries.filter(e => e.name !== "folder.json")

            FolderFile {}
        }
    }

    component FolderFile: Scope {
        id: file

        required property FileSystemEntry modelData

        readonly property bool isDesktop: !modelData.isDir && modelData.name.endsWith(".desktop")
        readonly property string appId: isDesktop ? modelData.name.slice(0, -8) : ""
        property string desktopText

        readonly property var item: ({
                key: modelData.path,
                name: field("Name") || modelData.name.replace(/\.(desktop|sh)$/, ""),
                comment: field("Comment") || Paths.shortenHome(modelData.path),
                icon: field("Icon") || (modelData.isDir ? "folder" : modelData.mimeType.replace("/", "-")),
                cover: "",
                path: modelData.path,
                entry: null
            })

        // Value from the [Desktop Entry] section of a .desktop file that isn't an installed app
        function field(name: string): string {
            const section = desktopText.split(/^\[(?!Desktop Entry\])/m)[0];
            return section.match(new RegExp(`^${name}\\s*=\\s*(.*)$`, "m"))?.[1].trim() ?? "";
        }

        FileView {
            path: file.isDesktop ? file.modelData.path : ""
            watchChanges: true
            printErrors: false
            onFileChanged: reload()
            onLoaded: file.desktopText = text()
        }
    }
}
