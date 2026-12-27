pragma Singleton

import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import Caelestia.Services
import qs.services
import qs.utils
import qs.modules.launcher

Searcher {
    id: root

    // Tools of this fork, on top of the actions in the config
    readonly property var tools: [
        {
            name: Tr.tr("Clipboard"),
            icon: "content_paste",
            description: Tr.tr("Search the clipboard history"),
            command: ["autocomplete", "clip"]
        },
        {
            name: Tr.tr("Emoji"),
            icon: "emoji_emotions",
            description: Tr.tr("Browse or search every emoji"),
            command: ["autocomplete", "emoji"]
        },
        {
            name: Tr.tr("OCR"),
            icon: "document_scanner",
            description: Tr.tr("Copy the text in a part of the screen"),
            command: ["ipc", "picker", "ocr"]
        },
        {
            name: Tr.tr("QR scanner"),
            icon: "qr_code_scanner",
            description: Tr.tr("Copy the QR code or barcode in a part of the screen"),
            command: ["ipc", "picker", "qrscan"]
        },
        {
            name: Tr.tr("Webcam mirror"),
            icon: "videocam",
            description: Tr.tr("Show a live picture from the webcam"),
            command: ["ipc", "webcam", "toggle"]
        }
    ]

    function transformSearch(search: string): string {
        return search.slice(GlobalConfig.launcher.actionPrefix.length);
    }

    list: variants.instances
    useFuzzy: GlobalConfig.launcher.useFuzzy.actions

    Variants {
        id: variants

        model: {
            const enableDangerous = GlobalConfig.launcher.enableDangerousActions;
            return [...GlobalConfig.launcher.actions.values.filter(a => a.enabled && (enableDangerous || !a.dangerous)), ...root.tools];
        }

        Action {}
    }

    component Action: QtObject {
        required property var modelData
        readonly property string name: modelData.name ? Tr.trMarked(modelData.name) : Tr.trCtx("Unnamed", "launcher action with no name")
        readonly property string desc: modelData.description ? Tr.trMarked(modelData.description) : Tr.trCtx("No description", "launcher action with no description")
        readonly property string icon: modelData.icon ?? "help_outline"
        readonly property list<string> command: modelData.command ?? []
        readonly property bool enabled: modelData.enabled ?? true
        readonly property bool dangerous: modelData.dangerous ?? false

        function onClicked(list: AppList): void {
            if (command.length === 0)
                return;

            if (command[0] === "autocomplete" && command.length > 1) {
                list.search.text = `${GlobalConfig.launcher.actionPrefix}${command[1]} `;
            } else if (command[0] === "setMode" && command.length > 1) {
                list.screenState.launcher = false;
                Colours.setMode(command[1] === "light" ? ColoursImpl.Light : ColoursImpl.Dark);
            } else if (command[0] === "ipc" && command.length > 2) {
                list.screenState.launcher = false;
                InternalIpc.call(command[1], command[2], command.slice(3));
            } else {
                list.screenState.launcher = false;
                if (!SessionManager.exec(command))
                    Quickshell.execDetached(command);
            }
        }
    }
}
