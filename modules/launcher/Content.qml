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
                    if (text.startsWith(`${GlobalConfig.launcher.actionPrefix}calc `))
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

        // The wallpaper carousel is horizontal, so it uses left/right instead (below)
        Keys.onUpPressed: {
            if (!list.showWallpapers)
                list.currentList?.decrementCurrentIndex();
        }
        Keys.onDownPressed: {
            if (!list.showWallpapers)
                list.currentList?.incrementCurrentIndex();
        }

        Keys.onEscapePressed: root.screenState.launcher = false

        Keys.onPressed: event => {
            // With a modifier, left/right still move the text cursor
            if (list.showWallpapers && !(event.modifiers & (Qt.ShiftModifier | Qt.ControlModifier)) && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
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
                if (list.folder.covers && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
                    list.currentList?.moveSideways(event.key === Qt.Key_Left ? -1 : 1);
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

        Component.onCompleted: forceActiveFocus()

        Connections {
            function onLauncherFolderChanged(): void {
                search.text = "";
                search.forceActiveFocus();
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
