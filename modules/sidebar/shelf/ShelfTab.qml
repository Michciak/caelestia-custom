pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.containers
import qs.components.controls
import qs.components.misc
import qs.services

// A place to put files down on the way from one window to another
Item {
    id: root

    required property ScreenState screenState

    readonly property var phone: KdeConnect.devices.find(d => d.paired) ?? null
    readonly property var present: Shelf.paths.filter(p => !Shelf.info[p]?.missing)

    // 1 while there is nothing on it: the drop area then takes the whole tab
    property real emptiness: Shelf.paths.length === 0 ? 1 : 0

    Component.onCompleted: Shelf.refresh()

    Behavior on emptiness {
        Anim {
            type: Anim.Emphasized
        }
    }

    FileDrop {
        id: drop

        anchors.fill: parent
        onFilesDropped: urls => Shelf.add(urls)
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.padding.medium
        spacing: Tokens.spacing.medium

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding.extraSmall
            Layout.rightMargin: Tokens.padding.extraSmall
            spacing: Tokens.spacing.small

            StyledText {
                Layout.fillWidth: true
                text: Tr.tr("Shelf")
                font: Tokens.font.body.medium
            }

            StyledText {
                visible: Shelf.paths.length > 0
                text: Tr.trN("%n file", "%n files", Shelf.paths.length)
                color: Colours.palette.m3outline
                font: Tokens.font.body.small
            }
        }

        Item {
            id: area

            Layout.fillWidth: true
            Layout.fillHeight: true

            StyledListView {
                id: list

                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: dropZone.top
                anchors.bottomMargin: Tokens.spacing.medium
                opacity: 1 - root.emptiness
                clip: true
                spacing: Tokens.spacing.extraSmall
                // Dragging takes a file along, so the list only scrolls with the wheel
                interactive: false

                WheelHandler {
                    // Only mice by default
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: event => {
                        const max = Math.max(0, list.contentHeight - list.height);
                        list.contentY = Math.max(0, Math.min(max, list.contentY - (event.pixelDelta.y || event.angleDelta.y / 2)));
                    }
                }

                add: Transition {
                    Anim {
                        property: "opacity"
                        from: 0
                        to: 1
                        type: Anim.DefaultEffects
                    }
                    Anim {
                        property: "scale"
                        from: 0.9
                        to: 1
                    }
                }
                remove: Transition {
                    Anim {
                        properties: "opacity,scale"
                        to: 0
                        type: Anim.DefaultEffects
                    }
                }
                displaced: Transition {
                    Anim {
                        property: "y"
                    }
                    // Cut short while it was fading in
                    Anim {
                        properties: "opacity,scale"
                        to: 1
                        type: Anim.DefaultEffects
                    }
                }

                model: ScriptModel {
                    values: [...Shelf.paths].reverse()
                }

                delegate: StyledRect {
                    id: file

                    required property string modelData
                    readonly property string name: modelData.slice(modelData.lastIndexOf("/") + 1)
                    readonly property var info: Shelf.info[modelData] ?? null
                    readonly property bool missing: info?.missing ?? false
                    readonly property bool isImage: /\.(png|jpe?g|webp|gif|bmp|svg)$/i.test(name) && !missing

                    width: list.width
                    implicitHeight: row.implicitHeight + Tokens.padding.small * 2
                    radius: Tokens.rounding.large
                    color: Colours.layer(Colours.palette.m3surfaceContainerHigh, 2)

                    StateLayer {
                        disabled: file.missing
                    }

                    DragSource {
                        id: source

                        enabled: !file.missing
                        paths: [file.modelData]
                        onTapped: {
                            root.screenState.sidebar = false;
                            Quickshell.execDetached(["xdg-open", file.modelData]);
                        }
                    }

                    RowLayout {
                        id: row

                        opacity: source.dragging ? 0.4 : file.missing ? 0.6 : 1
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: Tokens.padding.small
                        spacing: Tokens.spacing.medium

                        ClippingRectangle {
                            implicitWidth: 44
                            implicitHeight: 44
                            radius: Tokens.rounding.small
                            color: Colours.palette.m3secondaryContainer

                            MaterialIcon {
                                anchors.centerIn: parent
                                text: {
                                    if (file.missing)
                                        return "hide_source";
                                    if (file.info?.dir)
                                        return "folder";
                                    const ext = file.name.includes(".") ? file.name.split(".").pop().toLowerCase() : "";
                                    const kinds = {
                                        picture_as_pdf: ["pdf"],
                                        folder_zip: ["zip", "tar", "gz", "xz", "zst", "7z", "rar"],
                                        movie: ["mp4", "mkv", "webm", "mov", "avi"],
                                        music_note: ["mp3", "flac", "ogg", "opus", "wav", "m4a"],
                                        code: ["qml", "js", "ts", "py", "c", "cpp", "h", "rs", "go", "sh", "lua", "json", "html", "css", "java"],
                                        description: ["txt", "md", "doc", "docx", "odt"]
                                    };
                                    return Object.keys(kinds).find(k => kinds[k].includes(ext)) ?? "draft";
                                }
                                color: Colours.palette.m3onSecondaryContainer
                            }

                            Image {
                                anchors.fill: parent
                                visible: file.isImage && status === Image.Ready
                                source: file.isImage ? Shelf.toUri(file.modelData) : ""
                                sourceSize: Qt.size(96, 96)
                                asynchronous: true
                                fillMode: Image.PreserveAspectCrop
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                Layout.fillWidth: true
                                text: file.name
                                elide: Text.ElideMiddle
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: file.missing ? Tr.tr("No longer there") : file.info?.dir ? Tr.tr("Folder") : Shelf.sizeText(file.info?.size ?? 0)
                                color: Colours.palette.m3onSurfaceVariant
                                font: Tokens.font.body.small
                            }
                        }

                        IconButton {
                            icon: "close"
                            type: IconButton.Text
                            isRound: true
                            font: Tokens.font.icon.small
                            onClicked: Shelf.remove(file.modelData)
                        }
                    }
                }
            }

            // Where to drop: all of the tab when it is empty, a strip under the files otherwise
            StyledRect {
                id: dropZone

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 72 + (parent.height - 72) * Math.max(0, Math.min(1, root.emptiness))
                radius: Tokens.rounding.large
                color: drop.containsDrag ? Colours.palette.m3primaryContainer : "transparent"
                border.width: 2
                border.color: drop.containsDrag ? Colours.palette.m3primary : Colours.palette.m3outlineVariant

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width - Tokens.padding.large * 2
                    spacing: Tokens.spacing.extraSmall

                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: "move_to_inbox"
                        color: drop.containsDrag ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3outline
                    }

                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: drop.containsDrag ? Tr.tr("Let go to keep it here") : Shelf.paths.length === 0 ? Tr.tr("Drag files to the right edge of the screen to put them here") : Tr.tr("Drop files here")
                        color: drop.containsDrag ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3outline
                        font: Tokens.font.body.small
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight * opacity
            Layout.topMargin: -parent.spacing * (1 - opacity)
            opacity: Math.max(0, Math.min(1, 1 - root.emptiness))
            visible: opacity > 0
            spacing: Tokens.spacing.small

            // Everything at once
            IconTextButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 40
                icon: "drag_pan"
                text: Tr.tr("Drag all")
                type: TextButton.Tonal
                isRound: true
                opacity: allSource.dragging ? 0.5 : 1

                DragSource {
                    id: allSource

                    paths: root.present
                }
            }

            IconTextButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                visible: root.phone !== null
                Layout.preferredHeight: 40
                icon: "smartphone"
                text: Tr.tr("To phone")
                type: TextButton.Tonal
                isRound: true
                onClicked: KdeConnect.share(root.phone.id, root.present.map(Shelf.toUri))
            }

            IconButton {
                icon: "delete_sweep"
                type: IconButton.Tonal
                isRound: true
                implicitHeight: 40
                onClicked: Shelf.clear()
            }
        }
    }

    // Lets its parent be dragged into other windows as files
    component DragSource: Item {
        id: dragSource

        required property var paths
        property bool dragging

        signal tapped

        function start(): void {
            dragging = true;
        }

        anchors.fill: parent

        Drag.active: dragging
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction
        Drag.mimeData: ({
                "text/uri-list": paths.map(p => `${Shelf.toUri(p)}\r\n`).join(""),
                "text/plain": paths.join("\n")
            })
        Drag.onDragStarted: {
            root.screenState.shelfDrag = true;
            root.screenState.fileDrag = true;
        }
        Drag.onDragFinished: {
            dragging = false;
            root.screenState.shelfDrag = false;
        }

        TapHandler {
            onTapped: dragSource.tapped()
        }

        DragHandler {
            id: handler

            target: null
            // Drag.active can't follow this: the handler loses the pointer as soon as the drag has begun
            onActiveChanged: {
                if (active)
                    Qt.callLater(dragSource.start);
            }
            enabled: dragSource.enabled && dragSource.paths.length > 0
        }
    }
}
