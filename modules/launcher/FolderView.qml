pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.containers
import qs.components.controls
import qs.services
import qs.modules.launcher.services

// Inside of a launcher folder: header with a back button, then a list or a grid of covers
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

    readonly property var view: covers ? grid : list
    readonly property int count: results.length
    readonly property Item currentItem: view.currentItem

    readonly property real headerHeight: header.implicitHeight + Tokens.spacing.medium
    readonly property real viewHeight: {
        if (count === 0)
            return Tokens.sizes.launcher.itemHeight * 2;
        if (covers)
            return grid.cellHeight * Math.min(2, Math.ceil(count / grid.columns));
        return (Tokens.sizes.launcher.itemHeight + list.spacing) * Math.min(Config.launcher.maxShown, count) - list.spacing;
    }

    function open(item: var): void {
        Folders.launch(item);
        screenState.launcher = false;
    }

    // Same interface as the other launcher lists. In the grid these move by row.
    function incrementCurrentIndex(): void {
        view.currentIndex = Math.min(count - 1, view.currentIndex + (covers ? grid.columns : 1));
    }

    function decrementCurrentIndex(): void {
        if (covers)
            view.currentIndex = Math.max(0, view.currentIndex - grid.columns);
        else
            view.currentIndex = Math.max(0, view.currentIndex - 1);
    }

    function moveSideways(step: int): void {
        view.currentIndex = Math.max(0, Math.min(count - 1, view.currentIndex + step));
    }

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
            id: row

            required property var modelData

            implicitHeight: Tokens.sizes.launcher.itemHeight
            width: list.width

            StateLayer {
                radius: Tokens.rounding.large
                onClicked: root.open(row.modelData)
            }

            IconImage {
                id: rowIcon

                anchors.left: parent.left
                anchors.leftMargin: Tokens.padding.medium
                anchors.verticalCenter: parent.verticalCenter

                asynchronous: true
                source: Quickshell.iconPath(row.modelData.icon, "text-x-generic")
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
                    text: row.modelData.name
                    font: Tokens.font.body.medium
                    elide: Text.ElideRight
                }

                StyledText {
                    width: parent.width
                    text: row.modelData.comment
                    font: Tokens.font.body.small
                    color: Colours.palette.m3outline
                    elide: Text.ElideRight
                }
            }
        }
    }

    GridView {
        id: grid

        readonly property int columns: 3
        readonly property real pad: Tokens.padding.small
        readonly property real coverHeight: (cellWidth - pad * 2) * 1.5

        anchors.fill: parent
        anchors.topMargin: root.headerHeight

        visible: root.covers
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        cellWidth: Math.floor(width / columns)
        cellHeight: coverHeight + nameMetrics.height + pad * 3

        model: ScriptModel {
            values: root.covers ? root.results : []
            objectProp: "key"
            onValuesChanged: grid.currentIndex = 0
        }

        TextMetrics {
            id: nameMetrics

            text: "Ag"
            font: Tokens.font.body.medium
        }

        delegate: Item {
            id: tile

            required property var modelData

            width: grid.cellWidth
            height: grid.cellHeight

            StyledRect {
                anchors.fill: parent
                radius: Tokens.rounding.large
                color: Qt.alpha(Colours.palette.m3onSurface, tile.GridView.isCurrentItem ? 0.08 : 0)
            }

            StateLayer {
                radius: Tokens.rounding.large
                onClicked: root.open(tile.modelData)
            }

            StyledRect {
                id: cover

                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: grid.pad
                height: grid.coverHeight
                radius: Tokens.rounding.medium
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
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: grid.pad

                horizontalAlignment: Text.AlignHCenter
                text: tile.modelData.name
                font: Tokens.font.body.medium
                elide: Text.ElideRight
            }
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
