import QtQuick
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property var modelData
    required property var list

    readonly property bool isCurrent: ListView.isCurrentItem
    readonly property bool pinned: Clipboard.pins.includes(modelData?.preview ?? "")
    readonly property string thumbPath: modelData?.isImage ? `${Clipboard.thumbDir}/${modelData.id}` : ""
    property bool thumbReady

    function activate(paste: bool): void {
        Clipboard.copy(modelData, paste);
        list.screenState.launcher = false;
    }

    function onClicked(): void {
        activate(false);
    }

    implicitHeight: Tokens.sizes.launcher.itemHeight

    anchors.left: parent?.left
    anchors.right: parent?.right

    StateLayer {
        id: stateLayer

        radius: Tokens.rounding.large
        onClicked: root.onClicked()
    }

    Process {
        running: root.thumbPath !== ""
        command: ["sh", "-c", 'mkdir -p -m 700 "$1" && { [ -s "$1/$2" ] || printf "%s\\t" "$2" | cliphist decode > "$1/$2"; }', "sh", Clipboard.thumbDir, root.modelData?.id ?? ""]
        onExited: code => root.thumbReady = code === 0
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: Tokens.padding.medium
        anchors.rightMargin: Tokens.padding.medium
        anchors.topMargin: Tokens.padding.small
        anchors.bottomMargin: Tokens.padding.small

        Item {
            id: leading

            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            implicitWidth: root.modelData?.isImage ? Math.round(height * 1.5) : icon.implicitWidth

            MaterialIcon {
                id: icon

                anchors.centerIn: parent
                visible: !thumb.visible
                text: root.modelData?.isImage ? "image" : "content_paste"
                color: Colours.palette.onSurfaceVariant
                fontStyle: Tokens.font.icon.builders.large.scale(1.3).build()
            }

            ClipRect {
                id: thumb

                anchors.fill: parent
                visible: root.thumbReady
                radius: Tokens.rounding.small
                color: Colours.palette.surfaceContainerHigh

                Image {
                    anchors.fill: parent
                    source: root.thumbReady ? `file://${root.thumbPath}` : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 160
                }
            }
        }

        Column {
            anchors.left: leading.right
            anchors.right: actions.left
            anchors.leftMargin: Tokens.spacing.medium
            anchors.rightMargin: Tokens.spacing.small
            anchors.verticalCenter: parent.verticalCenter

            StyledText {
                width: parent.width
                text: root.modelData?.isImage ? Tr.tr("Image") : (root.modelData?.preview ?? "").trim()
                textFormat: Text.PlainText
                font: Tokens.font.body.medium
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            StyledText {
                width: parent.width
                visible: text !== ""
                text: [root.pinned ? Tr.tr("Pinned") : "", root.modelData?.info ?? ""].filter(Boolean).join(" · ")
                font: Tokens.font.body.small
                color: root.pinned ? Colours.palette.primary : Colours.palette.outline
                elide: Text.ElideRight
            }
        }

        Row {
            id: actions

            readonly property bool shown: stateLayer.containsMouse || pin.stateLayer.containsMouse || del.stateLayer.containsMouse || root.isCurrent

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Tokens.spacing.extraSmall
            opacity: shown || root.pinned ? 1 : 0

            IconButton {
                id: pin

                type: IconButton.Text
                icon: "keep"
                label.fill: root.pinned ? 1 : 0
                label.color: root.pinned ? Colours.palette.primary : Colours.palette.onSurfaceVariant
                onClicked: Clipboard.togglePin(root.modelData)
            }

            IconButton {
                id: del

                visible: actions.shown
                type: IconButton.Text
                icon: "delete"
                onClicked: Clipboard.remove(root.modelData)
            }

            Behavior on opacity {
                Anim {
                    type: Anim.DefaultEffects
                }
            }
        }
    }
}
