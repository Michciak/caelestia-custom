pragma ComponentBehavior: Bound

import QtQuick
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.launcher.services

Item {
    id: root

    required property ScreenState screenState
    required property var panels
    required property real maxHeight

    readonly property int padding: Tokens.padding.large
    readonly property int rounding: Tokens.rounding.extraLarge

    implicitWidth: listWrapper.width + padding * 2
    implicitHeight: search.height + listWrapper.height + chips.space + padding + search.anchors.bottomMargin

    Item {
        id: listWrapper

        implicitWidth: list.width
        implicitHeight: list.height + root.padding

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: search.top
        anchors.bottomMargin: root.padding + chips.space

        ContentList {
            id: list

            content: root
            screenState: root.screenState
            panels: root.panels
            maxHeight: root.maxHeight - search.implicitHeight - chips.space - root.padding * 3
            search: search
            padding: root.padding
            rounding: root.rounding
        }
    }

    FolderChips {
        id: chips

        readonly property bool shown: count > 0 && !list.folder && !search.text.startsWith(GlobalConfig.launcher.actionPrefix)
        property real space: shown ? implicitHeight + root.padding : 0

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: search.top
        anchors.margins: root.padding

        screenState: root.screenState
        enabled: shown
        visible: opacity > 0
        opacity: shown ? 1 : 0

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        Behavior on space {
            Anim {}
        }
    }

    SearchBar {
        id: search

        objectName: "launcherSearch"

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: root.padding
        anchors.bottomMargin: CUtils.clamp(root.padding - Config.border.thickness, 0, root.padding)

        topPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)
        bottomPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)

        placeholderText: list.folder ? Tr.tr("Search in %1").arg(list.folder.name) : Tr.tr("Type \"%1\" for commands").arg(GlobalConfig.launcher.actionPrefix)

        onAccepted: {
            // Return in the emoji picker is handled in Keys.onPressed, for the shift that pastes
            if (list.showEmojis)
                return;

            const currentItem = list.currentList?.currentItem;
            if (currentItem) {
                if (list.folder) {
                    list.currentList.open(currentItem.modelData);
                } else if (list.showWallpapers) {
                    if (Colours.scheme === "dynamic" && currentItem.modelData.path !== Wallpapers.actualCurrent)
                        Wallpapers.previewColourLock = true;
                    Wallpapers.setWallpaper(currentItem.modelData.path);
                    root.screenState.launcher = false;
                } else if (text.startsWith(GlobalConfig.launcher.actionPrefix)) {
                    if (list.showClipboard || text.startsWith(`${GlobalConfig.launcher.actionPrefix}calc `))
                        currentItem.onClicked();
                    else
                        currentItem.modelData.onClicked(list.currentList);
                } else if (currentItem.modelData.isFolder) {
                    root.screenState.launcherFolder = currentItem.modelData.name;
                } else {
                    Apps.launch(currentItem.modelData);
                    root.screenState.launcher = false;
                }
            }
        }

        // Wallpapers and covers are in a horizontal row, so they use left/right instead (below)
        Keys.onUpPressed: {
            if (list.showEmojis)
                list.currentList?.moveRows(-1);
            else if (!list.horizontal)
                list.currentList?.decrementCurrentIndex();
        }
        Keys.onDownPressed: {
            if (list.showEmojis)
                list.currentList?.moveRows(1);
            else if (!list.horizontal)
                list.currentList?.incrementCurrentIndex();
        }

        Keys.onEscapePressed: root.screenState.launcher = false

        Keys.onPressed: event => {
            const isReturn = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;

            // Left, right and tab step through the emoji grid
            if (list.showEmojis) {
                const plain = !(event.modifiers & (Qt.ShiftModifier | Qt.ControlModifier | Qt.AltModifier));
                let handled = true;
                if (isReturn)
                    list.currentList?.activate(!!(event.modifiers & Qt.ShiftModifier));
                else if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Left && plain))
                    list.currentList?.decrementCurrentIndex();
                else if (event.key === Qt.Key_Tab || (event.key === Qt.Key_Right && plain))
                    list.currentList?.incrementCurrentIndex();
                else
                    handled = false;
                if (handled) {
                    event.accepted = true;
                    return;
                }
            }

            // Clipboard: shift+return pastes, alt+p pins, delete removes
            if (list.showClipboard) {
                const item = list.currentList?.currentItem;
                let handled = !!item;
                if (isReturn && (event.modifiers & Qt.ShiftModifier))
                    item?.activate(true);
                else if (event.key === Qt.Key_P && (event.modifiers & Qt.AltModifier))
                    Clipboard.togglePin(item?.modelData);
                else if (event.key === Qt.Key_Delete && !selectedText && cursorPosition === text.length)
                    Clipboard.remove(item?.modelData);
                else
                    handled = false;
                if (handled) {
                    event.accepted = true;
                    return;
                }
            }

            // With a modifier, left/right still move the text cursor
            if (list.horizontal && !(event.modifiers & (Qt.ShiftModifier | Qt.ControlModifier)) && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
                if (event.key === Qt.Key_Left)
                    list.currentList?.decrementCurrentIndex();
                else
                    list.currentList?.incrementCurrentIndex();
                event.accepted = true;
                return;
            }

            if (list.folder) {
                if (event.key === Qt.Key_Backspace && !text) {
                    root.screenState.launcherFolder = "";
                    event.accepted = true;
                    return;
                }
            }

            if (!GlobalConfig.launcher.vimKeybinds)
                return;

            if (event.modifiers & Qt.ControlModifier) {
                if (event.key === Qt.Key_J || event.key === Qt.Key_N) {
                    list.currentList?.incrementCurrentIndex();
                    event.accepted = true;
                } else if (event.key === Qt.Key_K || event.key === Qt.Key_P) {
                    list.currentList?.decrementCurrentIndex();
                    event.accepted = true;
                }
            } else if (event.key === Qt.Key_Tab) {
                list.currentList?.incrementCurrentIndex();
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                list.currentList?.decrementCurrentIndex();
                event.accepted = true;
            }
        }

        // Text the launcher was asked to open with (IPC "launcher search")
        function takeRequest(): void {
            if (!root.screenState.launcherRequest)
                return;
            text = root.screenState.launcherRequest;
            root.screenState.launcherRequest = "";
            forceActiveFocus();
        }

        onTextChanged: root.screenState.launcherText = text

        Component.onCompleted: {
            forceActiveFocus();
            takeRequest();
        }

        Connections {
            function onLauncherFolderChanged(): void {
                search.text = "";
                search.forceActiveFocus();
            }

            function onLauncherRequestChanged(): void {
                search.takeRequest();
            }

            function onLauncherChanged(): void {
                if (!root.screenState.launcher)
                    search.text = "";
            }

            function onSessionChanged(): void {
                if (!root.screenState.session)
                    search.forceActiveFocus();
            }

            target: root.screenState
        }
    }
}
