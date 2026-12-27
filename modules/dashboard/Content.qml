pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.filedialog
import qs.services

Item {
    id: root

    required property ScreenState screenState
    required property FileDialog facePicker

    // Swipe distances (px) to change tab: while moving, and when a swipe ends early
    readonly property real swipeThreshold: 15
    readonly property real swipeSettleThreshold: 5
    // Sideways touchpad/wheel distance (px) needed to switch tab
    readonly property real wheelSwipeThreshold: 6

    readonly property var dashboardTabs: {
        const allTabs = [
            {
                key: "dash",
                component: dashComponent,
                iconName: "dashboard",
                text: Tr.tr("Dashboard"),
                enabled: Config.dashboard.showDashboard
            },
            {
                key: "calendar",
                component: calendarComponent,
                iconName: "calendar_month",
                text: Tr.tr("Calendar"),
                enabled: true
            },
            {
                key: "weather",
                component: weatherComponent,
                iconName: "cloud",
                text: Tr.tr("Weather"),
                enabled: Config.dashboard.showWeather
            },
            {
                key: "performance",
                component: performanceComponent,
                iconName: "speed",
                text: Tr.tr("Performance"),
                enabled: Config.dashboard.showPerformance
            },
            {
                key: "media",
                component: mediaComponent,
                iconName: "queue_music",
                text: Tr.tr("Media"),
                enabled: Config.dashboard.showMedia
            }
        ];
        return allTabs.filter(tab => tab.enabled);
    }

    readonly property real nonAnimWidth: dashboardTabs.length > 0 ? view.implicitWidth + viewWrapper.anchors.margins * 2 : 0
    readonly property real nonAnimHeight: dashboardTabs.length > 0 ? tabs.implicitHeight + tabs.anchors.topMargin + view.implicitHeight + viewWrapper.anchors.margins * 2 : 0

    function applyTabRequest(): void {
        const key = screenState.dashboardTabRequest;
        if (!key)
            return;
        const index = dashboardTabs.findIndex(t => t.key === key);
        if (index >= 0)
            screenState.dashboardTab = index;
        screenState.dashboardTabRequest = "";
    }

    implicitWidth: nonAnimWidth
    implicitHeight: nonAnimHeight

    Component.onCompleted: applyTabRequest()

    Connections {
        function onDashboardTabRequestChanged(): void {
            root.applyTabRequest();
        }

        target: root.screenState
    }

    Tabs {
        id: tabs

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: CUtils.clamp(anchors.margins - Config.border.thickness, 0, anchors.margins)
        anchors.margins: Tokens.padding.large

        nonAnimWidth: root.nonAnimWidth - anchors.margins * 2
        screenState: root.screenState
        tabs: root.dashboardTabs
    }

    ClipRect {
        id: viewWrapper

        anchors.top: tabs.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Tokens.padding.large

        radius: Tokens.rounding.large
        color: "transparent"

        Flickable {
            id: view

            readonly property int currentIndex: Math.min(root.screenState.dashboardTab, repeater.count - 1)
            readonly property Item currentItem: {
                CUtils.dependency(repeater.count); // Trigger update on count change
                return repeater.itemAt(currentIndex);
            }

            anchors.fill: parent

            flickableDirection: Flickable.HorizontalFlick

            implicitWidth: currentItem?.implicitWidth ?? 0
            implicitHeight: currentItem?.implicitHeight ?? 0

            contentX: currentItem?.x ?? 0
            contentWidth: row.implicitWidth
            contentHeight: row.implicitHeight

            onContentXChanged: {
                if (!moving || !currentItem)
                    return;

                // Switch tabs after a fixed short swipe distance, whatever the tab's width
                const x = contentX - currentItem.x;
                if (x > root.swipeThreshold)
                    root.screenState.dashboardTab = Math.min(root.screenState.dashboardTab + 1, tabs.count - 1);
                else if (x < -root.swipeThreshold)
                    root.screenState.dashboardTab = Math.max(root.screenState.dashboardTab - 1, 0);
            }

            function settle(): void {
                if (!currentItem)
                    return;

                const x = contentX - currentItem.x;
                if (x > root.swipeSettleThreshold)
                    root.screenState.dashboardTab = Math.min(root.screenState.dashboardTab + 1, tabs.count - 1);
                else if (x < -root.swipeSettleThreshold)
                    root.screenState.dashboardTab = Math.max(root.screenState.dashboardTab - 1, 0);
                contentX = Qt.binding(() => currentItem?.x ?? 0);
            }

            onDragEnded: settle()
            // Touchpad swipes scroll rather than drag, so settle when they stop too
            onMovementEnded: settle()

            RowLayout {
                id: row

                Repeater {
                    id: repeater

                    model: ScriptModel {
                        values: root.dashboardTabs
                    }

                    onCountChanged: {
                        if (root.screenState.dashboardTab >= count)
                            root.screenState.dashboardTab = Math.max(0, count - 1);
                    }

                    delegate: Loader {
                        id: paneLoader

                        required property int index
                        required property var modelData

                        Layout.alignment: Qt.AlignTop

                        sourceComponent: modelData.component

                        Component.onCompleted: active = Qt.binding(() => {
                            if (index === view.currentIndex)
                                return true;
                            const vx = Math.floor(view.visibleArea.xPosition * view.contentWidth);
                            const vex = Math.floor(vx + view.visibleArea.widthRatio * view.contentWidth);
                            return (vx >= x && vx <= x + implicitWidth) || (vex >= x && vex <= x + implicitWidth);
                        })
                    }
                }
            }

            Component {
                id: dashComponent

                Dash {
                    screenState: root.screenState
                    facePicker: root.facePicker
                }
            }

            Component {
                id: mediaComponent

                Media {
                    screenState: root.screenState
                }
            }

            Component {
                id: performanceComponent

                Performance {}
            }

            Component {
                id: weatherComponent

                WeatherTab {}
            }

            Component {
                id: calendarComponent

                CalendarTab {
                    screenState: root.screenState
                }
            }

            Behavior on contentX {
                Anim {}
            }
        }

        // Sideways touchpad/wheel swipes switch tabs: one tab per swipe, after a few pixels.
        // Sits above the tabs so cards that handle scrolling can't swallow the swipe;
        // vertical scrolling is passed through to them.
        MouseArea {
            property real acc
            property double lastEvent
            property bool fired

            anchors.fill: view
            z: 1
            acceptedButtons: Qt.NoButton

            onWheel: event => {
                const dx = event.pixelDelta.x !== 0 ? event.pixelDelta.x : event.angleDelta.x / 8;
                const dy = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 8;
                if (Math.abs(dx) <= Math.abs(dy)) {
                    event.accepted = false;
                    return;
                }

                // A pause between events starts a new swipe (momentum events keep the old one going)
                const now = Date.now();
                if (now - lastEvent > 250) {
                    acc = 0;
                    fired = false;
                }
                lastEvent = now;
                if (fired)
                    return;

                acc += dx;
                if (Math.abs(acc) >= root.wheelSwipeThreshold) {
                    if (acc < 0)
                        root.screenState.dashboardTab = Math.min(root.screenState.dashboardTab + 1, tabs.count - 1);
                    else
                        root.screenState.dashboardTab = Math.max(root.screenState.dashboardTab - 1, 0);
                    fired = true;
                }
            }
        }
    }

    Behavior on implicitWidth {
        Anim {}
    }

    Behavior on implicitHeight {
        Anim {}
    }
}
