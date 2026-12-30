import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland
import Quickshell.Widgets
import Caelestia.Config
import qs.services
import qs.utils
import qs.modules.bar.popouts.cards

Item {
    id: root

    required property PopoutState popouts

    implicitWidth: Hypr.activeToplevel ? layout.implicitWidth : -Tokens.padding.extraLargeIncreased
    implicitHeight: layout.implicitHeight

    ColumnLayout {
        id: layout

        anchors.centerIn: parent
        spacing: Tokens.spacing.medium

        Card {
            clickable: true
            onClicked: root.popouts.detachRequested("winfo")

            CardHead {
                image: Icons.getAppIcon(Hypr.activeToplevel?.lastIpcObject.class ?? "", "image-missing")
                title: Hypr.activeToplevel?.title ?? ""
                subtitle: Hypr.activeToplevel?.lastIpcObject.class ?? ""
                opens: true
            }
        }

        ClippingWrapperRectangle {
            color: "transparent"
            radius: Tokens.rounding.extraLarge

            ScreencopyView {
                captureSource: Hypr.activeToplevel?.wayland ?? null
                live: visible

                constraintSize.width: Tokens.sizes.bar.windowPreviewSize
                constraintSize.height: Tokens.sizes.bar.windowPreviewSize
            }
        }
    }
}
