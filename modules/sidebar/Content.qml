import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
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

    // How far apart pages are while they pass one another
    readonly property real travel: 48
    // Where a two-finger swipe has the open page
    property real swipe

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

        // Cuts the pages off at its rounded edge while they slide
        ClipRect {
            Layout.fillWidth: true
            Layout.fillHeight: true

            radius: Tokens.rounding.extraLarge
            color: Colours.tPalette.surfaceContainerLow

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

            color: Colours.tPalette.outlineVariant
        }
    }

    // Swiping sideways with two fingers goes through the tabs, the page following along. On top of everything to see
    // the swipe first, and passes on whatever isn't one
    MouseArea {
        id: swiper

        // What the scrolling under way is: not known yet, a swipe through the tabs, or something for the page
        property string gesture
        property real dx
        property real dy
        property bool done
        readonly property bool following: gesture === "tabs" && !done
        // The same as for clearing notifications
        readonly property real threshold: 50

        // Items with a use of their own for sideways swipes say so with swipesSideways. Looks through everything at
        // that point rather than following childAt, which stops at the likes of clipping layers
        function taken(item: Item, x: real, y: real): bool {
            if (item.swipesSideways ?? false) // qmllint disable missing-property
                return true;
            return item.children.some(c => {
                if (!c.enabled)
                    return false;
                const at = item.mapToItem(c, x, y);
                return c.contains(at) && taken(c, at.x, at.y);
            });
        }

        function decide(x: real, y: real): void {
            if (Math.max(Math.abs(dx), Math.abs(dy)) < 4)
                return;
            const at = mapToItem(layout, x, y);
            // To the right clears notifications (NotifDockList.qml), and there is no tab on that side of them anyway
            const page = Math.abs(dx) < Math.abs(dy) * 1.2 || (root.tabIndex === 0 && dx > 0) || taken(layout, at.x, at.y);
            gesture = page ? "page" : "tabs";
        }

        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: event => {
            idle.restart();
            // Only touchpads have these
            dx += event.pixelDelta.x;
            dy += event.pixelDelta.y;
            if (!gesture)
                decide(event.x, event.y);
            event.accepted = gesture === "tabs";
            if (!following)
                return;

            const next = root.tabs[root.tabIndex - Math.sign(dx)];
            if (!next) {
                // Nothing further that way, gives a little
                root.swipe = Math.sign(dx) * root.travel / 3 * (1 - Math.exp(-Math.abs(dx) / threshold));
            } else if (Math.abs(dx) < threshold) {
                root.swipe = dx / threshold * root.travel * 0.7;
            } else {
                // One tab a swipe, however long
                done = true;
                root.swipe = 0;
                root.screenState.sidebarTab = next;
            }
        }

        // There is no event for the fingers being lifted
        Timer {
            id: idle

            interval: 130
            onTriggered: {
                swiper.gesture = "";
                swiper.dx = 0;
                swiper.dy = 0;
                swiper.done = false;
                root.swipe = 0;
            }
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
        x: current ? root.swipe : (index < root.tabIndex ? -1 : 1) * root.travel
        asynchronous: true
        active: current || opacity > 0
        enabled: current
        opacity: shown ? 1 - Math.abs(root.swipe) / root.travel * 0.4 : 0
        visible: current || opacity > 0

        Behavior on x {
            enabled: !(page.current && swiper.following)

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
        inactiveColour: current ? Colours.palette.primary : Colours.tPalette.surfaceContainerLow
        inactiveOnColour: current ? Colours.palette.onPrimary : Colours.palette.onSurfaceVariant
        onClicked: root.screenState.sidebarTab = tab

        Behavior on openness {
            Anim {}
        }
    }
}
