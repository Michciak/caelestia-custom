import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.sidebar.shelf
import qs.modules.sidebar.timer
import qs.modules.sidebar.todo

Item {
    id: root

    required property Props props
    required property ScreenState screenState

    ColumnLayout {
        id: layout

        anchors.fill: parent
        spacing: Tokens.spacing.medium

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            Tab {
                tab: "notifs"
                icon: "notifications"
                text: Tr.tr("Notifications")
            }

            Tab {
                tab: "todo"
                icon: "checklist"
                text: Tr.tr("Tasks")
            }

            Tab {
                tab: "timer"
                icon: "timer"
                text: Tr.tr("Timer")
            }

            Tab {
                tab: "shelf"
                icon: "inventory_2"
                text: Tr.tr("Shelf")
            }
        }

        StyledRect {
            Layout.fillWidth: true
            Layout.fillHeight: true

            radius: Tokens.rounding.large
            color: Colours.tPalette.m3surfaceContainerLow

            NotifDock {
                objectName: "sidebarNotifications"

                visible: !["todo", "timer", "shelf"].includes(root.screenState.sidebarTab)
                props: root.props
                screenState: root.screenState
            }

            Loader {
                anchors.fill: parent
                active: root.screenState.sidebarTab === "timer"

                sourceComponent: TimerTab {}
            }

            Loader {
                anchors.fill: parent
                active: root.screenState.sidebarTab === "shelf"

                sourceComponent: ShelfTab {
                    screenState: root.screenState
                }
            }

            Loader {
                anchors.fill: parent
                active: root.screenState.sidebarTab === "todo"

                sourceComponent: TodoTab {
                    open: root.screenState.sidebar
                    screenState: root.screenState
                }
            }
        }

        StyledRect {
            Layout.topMargin: Tokens.padding.large - layout.spacing
            Layout.fillWidth: true
            implicitHeight: 1

            color: Colours.tPalette.m3outlineVariant
        }
    }

    // The open one with its name, the others only an icon
    component Tab: IconTextButton {
        id: tabButton

        required property string tab
        readonly property bool current: root.screenState.sidebarTab === tab

        Layout.fillWidth: true
        Layout.preferredWidth: current ? 3 : 1
        isRound: true
        verticalPadding: Tokens.padding.small
        spacing: current ? Tokens.spacing.small : 0
        label.visible: current
        inactiveColour: current ? Colours.palette.m3primary : Colours.tPalette.m3surfaceContainerLow
        inactiveOnColour: current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
        onClicked: root.screenState.sidebarTab = tab
    }
}
