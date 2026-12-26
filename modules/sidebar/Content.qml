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

    readonly property var tabs: ["notifs", "todo", "timer", "shelf"]
    readonly property int tabIndex: Math.max(0, tabs.indexOf(screenState.sidebarTab))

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

            radius: Tokens.rounding.extraLarge
            color: Colours.tPalette.m3surfaceContainerLow

            // Always there: it also puts away the popups of what it lists
            Page {
                tab: "notifs"
                active: true

                sourceComponent: Item {
                    NotifDock {
                        objectName: "sidebarNotifications"

                        props: root.props
                        screenState: root.screenState
                    }
                }
            }

            Page {
                tab: "todo"

                sourceComponent: TodoTab {
                    open: root.screenState.sidebar
                    screenState: root.screenState
                }
            }

            Page {
                tab: "timer"

                sourceComponent: TimerTab {}
            }

            Page {
                tab: "shelf"

                sourceComponent: ShelfTab {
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

    // Built in the background, as doing it at once holds up the frame the animation starts on. Fades in once it is
    // there, coming from the side its tab is on
    component Page: Loader {
        id: page

        required property string tab
        readonly property int index: root.tabs.indexOf(tab)
        readonly property bool current: index === root.tabIndex
        readonly property bool shown: current && status === Loader.Ready

        width: parent.width
        height: parent.height
        x: current ? 0 : (index < root.tabIndex ? -1 : 1) * Tokens.padding.extraLarge
        asynchronous: true
        active: current || opacity > 0
        enabled: current
        opacity: shown ? 1 : 0
        visible: current || opacity > 0

        Behavior on x {
            Anim {}
        }

        Behavior on opacity {
            Anim {
                type: page.shown ? Anim.DefaultEffects : Anim.FastEffects
            }
        }
    }

    // The open one with its name, the others only an icon
    component Tab: IconTextButton {
        id: tabButton

        required property string tab
        readonly property bool current: root.screenState.sidebarTab === tab
        property real openness: current ? 1 : 0

        Layout.fillWidth: true
        Layout.preferredWidth: 10 + 20 * openness
        Layout.preferredHeight: 40
        isRound: true
        verticalPadding: Tokens.padding.small
        spacing: Tokens.spacing.small * labelReveal
        labelReveal: Math.max(0, Math.min(1, openness))
        inactiveColour: current ? Colours.palette.m3primary : Colours.tPalette.m3surfaceContainerLow
        inactiveOnColour: current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
        onClicked: root.screenState.sidebarTab = tab

        Behavior on openness {
            Anim {}
        }
    }
}
