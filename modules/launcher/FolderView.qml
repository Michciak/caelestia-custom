pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.containers
import qs.components.controls
import qs.components.effects
import qs.services
import qs.modules.launcher.services

// Inside of a launcher folder: header with a back button, then a list or a
// single row of covers, browsed with left/right like the wallpapers
Item {
    id: root

    required property var folder
    required property SearchBar search
    required property ScreenState screenState
    required property real maxHeight

    readonly property bool covers: folder?.covers ?? false
    readonly property var results: {
        const items = folder?.items ?? [];
        const words = search.text.toLowerCase().split(/\s+/).filter(w => w);
        return items.filter(i => words.every(w => i.name.toLowerCase().includes(w)));
    }

    readonly property var view: covers ? row : list
    readonly property int count: results.length
    readonly property Item currentItem: view.currentItem

    readonly property real headerHeight: header.implicitHeight + Tokens.spacing.small
    readonly property real viewHeight: {
        if (count === 0)
            return Tokens.sizes.launcher.itemHeight * 2;
        if (covers)
            return row.itemHeight;
        return (Tokens.sizes.launcher.itemHeight + list.spacing) * Math.min(Config.launcher.maxShown, count) - list.spacing;
    }

    function open(item: var): void {
        Folders.launch(item);
        screenState.launcher = false;
    }

    // Same interface as the other launcher lists
    function incrementCurrentIndex(): void {
        view.currentIndex = Math.min(count - 1, view.currentIndex + 1);
    }

    function decrementCurrentIndex(): void {
        view.currentIndex = Math.max(0, view.currentIndex - 1);
    }

    // Based on the whole folder, so the width doesn't jump while searching
    implicitWidth: covers ? Math.max(Tokens.sizes.launcher.itemWidth, Math.min(folder.items.length, row.maxItems) * row.itemWidth) : Tokens.sizes.launcher.itemWidth
    implicitHeight: Math.min(maxHeight, headerHeight + viewHeight)

    Header {
        id: header

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
    }

    StyledListView {
        id: list

        anchors.fill: parent
        anchors.topMargin: root.headerHeight

        visible: !root.covers
        clip: true
        spacing: Tokens.spacing.small
        model: ScriptModel {
            values: root.covers ? [] : root.results
            objectProp: "key"
            onValuesChanged: list.currentIndex = 0
        }

        highlightFollowsCurrentItem: false
        highlight: StyledRect {
            radius: Tokens.rounding.large
            color: Colours.palette.m3onSurface
            opacity: 0.08

            y: list.currentItem?.y ?? 0
            implicitWidth: list.width
            implicitHeight: list.currentItem?.implicitHeight ?? 0

            Behavior on y {
                Anim {}
            }
        }

        delegate: Item {
            id: line

            required property var modelData

            implicitHeight: Tokens.sizes.launcher.itemHeight
            width: list.width

            StateLayer {
                radius: Tokens.rounding.large
                onClicked: root.open(line.modelData)
            }

            IconImage {
                id: rowIcon

                anchors.left: parent.left
                anchors.leftMargin: Tokens.padding.medium
                anchors.verticalCenter: parent.verticalCenter

                asynchronous: true
                source: Quickshell.iconPath(line.modelData.icon, "text-x-generic")
                implicitSize: (parent.height - Tokens.padding.small * 2) * 0.8
            }

            Column {
                anchors.left: rowIcon.right
                anchors.right: parent.right
                anchors.leftMargin: Tokens.spacing.medium
                anchors.rightMargin: Tokens.padding.medium
                anchors.verticalCenter: parent.verticalCenter

                StyledText {
                    width: parent.width
                    text: line.modelData.name
                    font: Tokens.font.body.medium
                    elide: Text.ElideRight
                }

                StyledText {
                    width: parent.width
                    text: line.modelData.comment
                    font: Tokens.font.body.small
                    color: Colours.palette.m3outline
                    elide: Text.ElideRight
                }
            }
        }
    }

    ListView {
        id: row

        readonly property real pad: Tokens.padding.extraSmall
        readonly property real coverWidth: 180
        readonly property real coverHeight: coverWidth * 1.5
        readonly property real itemWidth: coverWidth + pad * 2
        readonly property real itemHeight: coverHeight + nameMetrics.height + Tokens.spacing.extraSmall + pad
        readonly property int maxItems: {
            const screenWidth = (QsWindow.window as QsWindow)?.screen?.width ?? 0;
            return Math.max(3, Math.min(Config.launcher.maxWallpapers, Math.floor(screenWidth * 0.8 / itemWidth)));
        }

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: root.headerHeight
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width, count * itemWidth)

        visible: root.covers
        clip: true
        orientation: ListView.Horizontal
        boundsBehavior: Flickable.StopAtBounds

        // Keep the selected cover in the middle when there are more than fit
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: (width - itemWidth) / 2
        preferredHighlightEnd: (width + itemWidth) / 2
        highlightMoveDuration: Tokens.anim.durations.normal

        model: ScriptModel {
            values: root.covers ? root.results : []
            objectProp: "key"
            onValuesChanged: row.currentIndex = 0
        }

        TextMetrics {
            id: nameMetrics

            text: "Ag"
            font: Tokens.font.body.medium
        }

        delegate: Item {
            id: tile

            required property var modelData
            readonly property bool current: ListView.isCurrentItem

            width: row.itemWidth
            height: row.itemHeight
            scale: current ? 1 : 0.9

            Behavior on scale {
                Anim {}
            }

            StateLayer {
                radius: Tokens.rounding.large
                onClicked: root.open(tile.modelData)
            }

            Elevation {
                anchors.fill: cover
                radius: cover.radius
                opacity: tile.current ? 1 : 0
                level: 4

                Behavior on opacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }
            }

            StyledRect {
                id: cover

                anchors.horizontalCenter: parent.horizontalCenter
                y: row.pad
                width: row.coverWidth
                height: row.coverHeight
                radius: Tokens.rounding.large
                color: Colours.tPalette.m3surfaceContainerHigh

                // No cover art: show the app icon instead
                IconImage {
                    anchors.centerIn: parent
                    visible: art.status !== Image.Ready
                    asynchronous: true
                    source: Quickshell.iconPath(tile.modelData.icon, "applications-games")
                    implicitSize: parent.width * 0.45
                }

                ClipRect {
                    anchors.fill: parent
                    visible: art.status === Image.Ready
                    radius: cover.radius

                    Image {
                        id: art

                        anchors.fill: parent
                        asynchronous: true
                        source: tile.modelData.cover ? `file://${tile.modelData.cover}` : ""
                        fillMode: Image.PreserveAspectCrop
                    }
                }
            }

            StyledText {
                anchors.top: cover.bottom
                anchors.topMargin: Tokens.spacing.extraSmall
                anchors.horizontalCenter: parent.horizontalCenter
                width: cover.width

                horizontalAlignment: Text.AlignHCenter
                renderType: Text.QtRendering
                text: tile.modelData.name
                font: Tokens.font.body.medium
                elide: Text.ElideRight
            }
        }

        CustomMouseArea {
            function onWheel(event: WheelEvent): void {
                if (event.angleDelta.y > 0)
                    root.decrementCurrentIndex();
                else if (event.angleDelta.y < 0)
                    root.incrementCurrentIndex();
            }

            anchors.fill: parent
            acceptedButtons: Qt.NoButton
        }
    }

    component Header: Item {
        implicitHeight: Math.max(back.implicitHeight, title.implicitHeight)

        IconButton {
            id: back

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            isRound: true
            icon: "arrow_back"
            onClicked: root.screenState.launcherFolder = ""
        }

        MaterialIcon {
            id: icon

            anchors.left: back.right
            anchors.leftMargin: Tokens.spacing.medium
            anchors.verticalCenter: parent.verticalCenter
            text: root.folder?.icon ?? ""
            color: Colours.palette.m3primary
            fontStyle: Tokens.font.icon.medium
        }

        StyledText {
            id: title

            anchors.left: icon.right
            anchors.leftMargin: Tokens.spacing.small
            anchors.verticalCenter: parent.verticalCenter
            text: root.folder?.name ?? ""
            font: Tokens.font.title.medium
        }

        StyledText {
            anchors.right: parent.right
            anchors.rightMargin: Tokens.padding.medium
            anchors.verticalCenter: parent.verticalCenter
            text: Tr.trN("%n item", "%n items", root.folder?.items.length ?? 0)
            font: Tokens.font.body.small
            color: Colours.palette.m3onSurfaceVariant
        }
    }
}
