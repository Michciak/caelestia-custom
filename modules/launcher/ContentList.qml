pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.utils
import qs.modules.launcher.services

Item {
    id: root

    required property var content
    required property ScreenState screenState
    required property var panels
    required property real maxHeight
    required property SearchBar search
    required property int padding
    required property int rounding

    readonly property var folder: Folders.get(screenState.launcherFolder)
    property var shownFolder // Keeps the folder visible while it fades out
    onFolderChanged: {
        if (folder)
            shownFolder = folder;
    }

    readonly property bool showWallpapers: !folder && search.text.startsWith(`${GlobalConfig.launcher.actionPrefix}wallpaper `)
    readonly property bool showEmojis: !folder && search.text.startsWith(`${GlobalConfig.launcher.actionPrefix}emoji `)
    readonly property bool showClipboard: !folder && search.text.startsWith(`${GlobalConfig.launcher.actionPrefix}clip `)
    readonly property bool horizontal: showWallpapers || (folder?.covers ?? false) // Browsed with left/right
    readonly property var currentList: folder ? folderView.item : showWallpapers ? wallpaperList.item : showEmojis ? emojiPicker.item : appList.item // Can be either ListView or PathView, so can't type properly
    property string animState: folder ? "folder" : showWallpapers ? "wallpapers" : showEmojis ? "emojis" : "apps"

    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom

    clip: true
    state: animState

    states: [
        State {
            name: "apps"

            PropertyChanges {
                root.implicitWidth: root.Tokens.sizes.launcher.itemWidth
                root.implicitHeight: Math.min(root.maxHeight, appList.implicitHeight > 0 ? appList.implicitHeight : empty.implicitHeight)
                appList.active: true
            }

            AnchorChanges {
                anchors.left: root.parent.left
                anchors.right: root.parent.right
            }
        },
        State {
            name: "wallpapers"

            PropertyChanges {
                root.implicitWidth: Math.max(root.Tokens.sizes.launcher.itemWidth * 1.2, wallpaperList.implicitWidth)
                root.implicitHeight: root.Tokens.sizes.launcher.wallpaperHeight
                wallpaperList.active: true
            }
        },
        State {
            name: "emojis"

            PropertyChanges {
                root.implicitWidth: root.Tokens.sizes.launcher.itemWidth
                root.implicitHeight: Math.min(root.maxHeight, root.Tokens.sizes.launcher.itemHeight * 8)
                emojiPicker.active: true
            }
        },
        State {
            name: "folder"

            PropertyChanges {
                root.implicitWidth: Math.max(root.Tokens.sizes.launcher.itemWidth, folderView.implicitWidth)
                root.implicitHeight: Math.min(root.maxHeight, folderView.implicitHeight)
                folderView.active: true
            }
        }
    ]

    Behavior on animState {
        SequentialAnimation {
            Anim {
                target: root
                property: "opacity"
                from: 1
                to: 0
                type: Anim.DefaultEffects
            }
            PropertyAction {}
            Anim {
                target: root
                property: "opacity"
                from: 0
                to: 1
                type: Anim.DefaultEffects
            }
        }
    }

    Loader {
        id: appList

        active: false

        anchors.fill: parent

        sourceComponent: AppList {
            objectName: "launcherAppList"

            search: root.search
            screenState: root.screenState
        }
    }

    Loader {
        id: folderView

        active: false

        anchors.fill: parent

        sourceComponent: FolderView {
            objectName: "launcherFolderView"

            folder: root.shownFolder
            search: root.search
            screenState: root.screenState
            maxHeight: root.maxHeight
        }
    }

    Loader {
        id: emojiPicker

        active: false

        anchors.fill: parent

        sourceComponent: EmojiPicker {
            objectName: "launcherEmojiPicker"

            search: root.search
            screenState: root.screenState
        }
    }

    Loader {
        id: wallpaperList

        asynchronous: true
        active: false

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter

        sourceComponent: WallpaperList {
            objectName: "launcherWallpaperList"

            search: root.search
            screenState: root.screenState
            panels: root.panels
            content: root.content
        }
    }

    Row {
        id: empty

        visible: !root.showEmojis // Has its own
        opacity: root.currentList?.count === 0 ? 1 : 0
        scale: root.currentList?.count === 0 ? 1 : 0.5

        spacing: Tokens.spacing.medium
        padding: Tokens.padding.large

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter

        MaterialIcon {
            text: root.folder ? root.folder.icon : root.state === "wallpapers" ? "wallpaper_slideshow" : "manage_search"
            color: Colours.palette.onSurfaceVariant
            fontStyle: Tokens.font.icon.extraLarge

            anchors.verticalCenter: parent.verticalCenter
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter

            StyledText {
                text: root.state === "wallpapers" ? Tr.tr("No wallpapers found") : Tr.tr("No results")
                color: Colours.palette.onSurfaceVariant
                font: Tokens.font.body.builders.large.weight(Font.Medium).build()
            }

            StyledText {
                text: root.folder && root.folder.items.length === 0 ? Tr.tr("Put shortcuts in %1").arg(Paths.shortenHome(root.folder.path)) : root.state === "wallpapers" && Wallpapers.model.entries.length === 0 ? Tr.tr("Try putting some wallpapers in %1").arg(Paths.shortenHome(LibConfig.wallpapersDir)) : Tr.tr("Try searching for something else")
                color: Colours.palette.onSurfaceVariant
                font: Tokens.font.body.medium
            }
        }

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        Behavior on scale {
            Anim {}
        }
    }

    Behavior on implicitWidth {
        enabled: root.screenState.launcher

        Anim {}
    }

    Behavior on implicitHeight {
        enabled: root.screenState.launcher

        Anim {}
    }
}
