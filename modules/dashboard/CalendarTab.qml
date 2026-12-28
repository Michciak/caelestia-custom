pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.containers
import qs.services
import qs.modules.calendar

// Dashboard tab: large month grid (week + day highlighted) with the selected day's agenda beside it.
Item {
    id: root

    required property ScreenState screenState

    readonly property date selected: screenState.calendarSelected
    readonly property var dayEvents: Calendar.eventsOn(selected)
    readonly property var locale: Qt.locale("en_GB")

    implicitWidth: layout.implicitWidth
    implicitHeight: layout.implicitHeight

    RowLayout {
        id: layout

        anchors.fill: parent
        spacing: Tokens.spacing.large

        StyledRect {
            Layout.alignment: Qt.AlignTop
            implicitWidth: monthView.implicitWidth + Tokens.padding.large * 2
            implicitHeight: monthView.implicitHeight + Tokens.padding.large * 2
            radius: Tokens.rounding.large
            color: Colours.tPalette.surfaceContainer

            MonthView {
                id: monthView

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                large: true
                trimRows: true
                onDayClicked: day => root.screenState.calendarSelected = day

                // MonthView changes its own month/selection, so push updates instead of binding
                function show(day: date): void {
                    selected = day;
                    month = new Date(day.getFullYear(), day.getMonth(), 1);
                    mode = "days";
                }

                Component.onCompleted: show(root.selected)

                Connections {
                    function onCalendarSelectedChanged(): void {
                        monthView.show(root.screenState.calendarSelected);
                    }

                    target: root.screenState
                }
            }
        }

        StyledRect {
            Layout.fillHeight: true
            Layout.preferredWidth: 340
            radius: Tokens.rounding.large
            color: Colours.tPalette.surfaceContainer

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                ColumnLayout {
                    spacing: 0

                    StyledText {
                        text: root.locale.standaloneDayName(root.selected.getDay(), Locale.LongFormat)
                        color: Colours.palette.primary
                        font: Tokens.font.title.builders.medium.weight(Font.DemiBold).build()
                    }

                    StyledText {
                        text: root.selected.getDate() + " " + root.locale.standaloneMonthName(root.selected.getMonth(), Locale.LongFormat) + " " + root.selected.getFullYear()
                        color: Colours.palette.onSurfaceVariant
                        font: Tokens.font.body.small
                    }
                }

                // Empty / not configured / error states
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: root.dayEvents.length === 0
                    spacing: Tokens.spacing.small

                    Item {
                        Layout.fillHeight: true
                    }

                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: Calendar.calendars.length === 0 ? "link" : "event_available"
                        color: Colours.palette.outline
                        font: Tokens.font.icon.builders.large.build()
                    }

                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        color: Colours.palette.outline
                        text: {
                            if (!Calendar.loaded)
                                return Tr.tr("Loading…");
                            if (Calendar.calendars.length === 0)
                                return Tr.tr("No calendars yet. Add your Google secret iCal link to ~/.config/caelestia/calendar.json");
                            return Tr.tr("Nothing planned");
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }
                }

                StyledListView {
                    id: list

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: root.dayEvents.length > 0
                    clip: true
                    spacing: Tokens.spacing.small
                    model: root.dayEvents

                    delegate: EventItem {
                        width: list.width
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: Calendar.errors.length > 0
                    wrapMode: Text.WordWrap
                    color: Colours.palette.error
                    font: Tokens.font.label.small
                    text: Tr.tr("Sync problem: %1").arg(Calendar.errors.join("; "))
                }
            }
        }
    }

    component EventItem: StyledRect {
        id: item

        required property var modelData
        property bool expanded

        implicitHeight: content.implicitHeight + Tokens.padding.medium * 2
        radius: Tokens.rounding.medium
        color: Colours.tPalette.surfaceContainerHigh

        StateLayer {
            radius: item.radius
            color: Colours.palette.onSurface
            disabled: !item.expanded && !title.truncated && !item.modelData.location && !item.modelData.description
            onClicked: item.expanded = !item.expanded
        }

        RowLayout {
            id: content

            anchors.fill: parent
            anchors.margins: Tokens.padding.medium
            spacing: Tokens.spacing.medium

            StyledRect {
                Layout.fillHeight: true
                implicitWidth: 4
                radius: Tokens.rounding.full
                color: item.modelData.colour
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                StyledText {
                    id: title

                    Layout.fillWidth: true
                    text: item.modelData.title
                    wrapMode: item.expanded ? Text.Wrap : Text.NoWrap
                    elide: item.expanded ? Text.ElideNone : Text.ElideRight
                    color: Colours.palette.onSurface
                    font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Calendar.timeRange(item.modelData) + (Calendar.calendars.length > 1 ? " · " + item.modelData.calendar : "")
                    color: Colours.palette.onSurfaceVariant
                    font: Tokens.font.body.small
                }

                // Statutory day off (public holiday)
                StyledRect {
                    Layout.topMargin: 2
                    visible: item.modelData.dayOff ?? false
                    implicitWidth: dayOffLabel.implicitWidth + Tokens.padding.medium * 2
                    implicitHeight: dayOffLabel.implicitHeight + 4
                    radius: Tokens.rounding.full
                    color: Colours.palette.primaryContainer

                    StyledText {
                        id: dayOffLabel

                        anchors.centerIn: parent
                        text: "Dzień ustawowo wolny"
                        color: Colours.palette.onPrimaryContainer
                        font: Tokens.font.label.small
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: item.expanded && item.modelData.location !== ""
                    text: item.modelData.location
                    wrapMode: Text.WordWrap
                    color: Colours.palette.onSurfaceVariant
                    font: Tokens.font.body.small
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: item.expanded && item.modelData.description !== ""
                    text: item.modelData.description
                    wrapMode: Text.WordWrap
                    maximumLineCount: 8
                    elide: Text.ElideRight
                    color: Colours.palette.onSurfaceVariant
                    font: Tokens.font.body.small
                }
            }
        }
    }
}
