pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import M3Shapes
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.services as Services

// Dashboard card: this week as a row of days (with event dots) and the next
// few upcoming events. Clicking a day or event opens the Calendar tab on that
// day; clicking anywhere else opens it on today.
Item {
    id: root

    required property ScreenState screenState

    readonly property var locale: Qt.locale("en_GB")
    property date now: new Date()
    // Monday of the shown week
    property date weekStart: mondayOf(new Date())
    readonly property int upcomingCount: 3
    readonly property var upcoming: {
        const t = now.getTime();
        return Services.Calendar.events.filter(e => e.end > t).slice(0, upcomingCount);
    }

    function mondayOf(d: date): date {
        return new Date(d.getFullYear(), d.getMonth(), d.getDate() - (d.getDay() + 6) % 7);
    }

    function sameDay(a: date, b: date): bool {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    function openOn(day: date): void {
        screenState.calendarSelected = day;
        screenState.dashboardTabRequest = "calendar";
    }

    function dayLabel(d: date): string {
        const today = new Date(now.getFullYear(), now.getMonth(), now.getDate());
        const diff = Math.round((new Date(d.getFullYear(), d.getMonth(), d.getDate()) - today) / 86400000);
        if (diff <= 0)
            return Tr.tr("Today");
        if (diff === 1)
            return Tr.tr("Tomorrow");
        return `${locale.dayName(d.getDay(), Locale.ShortFormat)} ${d.getDate()}`;
    }

    function timeLabel(ev: var): string {
        if (ev.allDay)
            return Tr.tr("All day");
        const s = new Date(ev.start);
        if (ev.start <= now.getTime())
            return Tr.tr("Now");
        return `${Services.Calendar.pad(s.getHours())}:${Services.Calendar.pad(s.getMinutes())}`;
    }

    anchors.left: parent.left
    anchors.right: parent.right
    implicitHeight: layout.implicitHeight + Tokens.padding.large * 2

    TextMetrics {
        id: pillMetrics

        text: Tr.tr("Tomorrow")
        font: Tokens.font.label.medium
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: {
            const before = root.now;
            root.now = new Date();
            // Follow the current week across midnight if it was being shown
            if (!root.sameDay(before, root.now) && root.sameDay(root.weekStart, root.mondayOf(before)))
                root.weekStart = root.mondayOf(root.now);
        }
    }

    // Background click: open the Calendar tab on today
    StateLayer {
        radius: Tokens.rounding.extraLarge
        color: Colours.palette.m3onSurface
        onClicked: root.openOn(new Date())
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: event => {
            if (Math.abs(event.angleDelta.x) >= Math.abs(event.angleDelta.y)) {
                event.accepted = false;
                return;
            }
            root.weekStart = new Date(root.weekStart.getFullYear(), root.weekStart.getMonth(), root.weekStart.getDate() + (event.angleDelta.y > 0 ? -7 : 7));
        }
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.small

        // Header: month of the shown week + week navigation
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.extraSmall

            IconButton {
                isRound: true
                icon: "chevron_left"
                type: IconButton.Text
                font: Tokens.font.icon.builders.small.weight(Font.Bold).build()
                padding: Tokens.padding.small
                onClicked: root.weekStart = new Date(root.weekStart.getFullYear(), root.weekStart.getMonth(), root.weekStart.getDate() - 7)
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                color: Colours.palette.m3primary
                font: Tokens.font.title.builders.small.capitalisation(Font.Capitalize).build()
                text: {
                    const end = new Date(root.weekStart.getFullYear(), root.weekStart.getMonth(), root.weekStart.getDate() + 6);
                    const m1 = root.locale.standaloneMonthName(root.weekStart.getMonth(), Locale.LongFormat);
                    if (root.weekStart.getMonth() === end.getMonth())
                        return `${m1} ${end.getFullYear()}`;
                    const m2 = root.locale.standaloneMonthName(end.getMonth(), Locale.ShortFormat);
                    return `${root.locale.standaloneMonthName(root.weekStart.getMonth(), Locale.ShortFormat)} – ${m2} ${end.getFullYear()}`;
                }
            }

            IconButton {
                visible: !root.sameDay(root.weekStart, root.mondayOf(root.now))
                isRound: true
                icon: "today"
                type: IconButton.Text
                font: Tokens.font.icon.builders.small.build()
                padding: Tokens.padding.small
                onClicked: root.weekStart = root.mondayOf(root.now)
            }

            IconButton {
                isRound: true
                icon: "chevron_right"
                type: IconButton.Text
                font: Tokens.font.icon.builders.small.weight(Font.Bold).build()
                padding: Tokens.padding.small
                onClicked: root.weekStart = new Date(root.weekStart.getFullYear(), root.weekStart.getMonth(), root.weekStart.getDate() + 7)
            }
        }

        // Week strip
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.extraSmall

            Repeater {
                model: 7

                Item {
                    id: day

                    required property int index
                    readonly property date date: new Date(root.weekStart.getFullYear(), root.weekStart.getMonth(), root.weekStart.getDate() + index)
                    readonly property bool isToday: root.sameDay(date, root.now)
                    readonly property bool weekend: index >= 5
                    readonly property var dots: Services.Calendar.coloursOn(date, 3)

                    Layout.fillWidth: true
                    implicitHeight: dayCol.implicitHeight + Tokens.padding.small * 2

                    StateLayer {
                        radius: Tokens.rounding.large
                        color: Colours.palette.m3onSurface
                        onClicked: root.openOn(day.date)
                    }

                    ColumnLayout {
                        id: dayCol

                        anchors.centerIn: parent
                        spacing: Tokens.spacing.extraSmall

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.locale.dayName(day.date.getDay(), Locale.ShortFormat)
                            color: day.weekend ? Colours.palette.m3tertiary : Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.body.builders.small.weight(Font.Medium).build()
                        }

                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: 34
                            implicitHeight: 34

                            MaterialShape {
                                anchors.centerIn: parent
                                visible: day.isToday
                                implicitSize: 34
                                shape: MaterialShape.Sunny
                                color: Colours.palette.m3primary
                            }

                            StyledText {
                                anchors.centerIn: parent
                                text: day.date.getDate()
                                color: day.isToday ? Colours.palette.m3onPrimary : day.weekend ? Colours.palette.m3tertiary : Colours.palette.m3onSurface
                                font: Tokens.font.body.builders.medium.weight(day.isToday ? Font.Bold : Font.Normal).build()
                            }
                        }

                        Row {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredHeight: 4
                            spacing: 2

                            Repeater {
                                model: day.dots

                                StyledRect {
                                    required property string modelData

                                    implicitWidth: 4
                                    implicitHeight: 4
                                    radius: Tokens.rounding.full
                                    color: modelData
                                }
                            }
                        }
                    }
                }
            }
        }

        StyledText {
            Layout.topMargin: Tokens.spacing.small
            text: Tr.tr("Up next")
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.label.medium
        }

        // Upcoming events (fixed number of rows so the card height stays stable)
        Repeater {
            model: root.upcomingCount

            Item {
                id: row

                required property int index
                readonly property var ev: root.upcoming[index] ?? null

                Layout.fillWidth: true
                implicitHeight: 40

                StyledText {
                    visible: row.index === 0 && !row.ev
                    anchors.verticalCenter: parent.verticalCenter
                    text: Services.Calendar.loaded ? Tr.tr("Nothing coming up") : Tr.tr("Loading…")
                    color: Colours.palette.m3outline
                    font: Tokens.font.body.small
                }

                StyledRect {
                    anchors.fill: parent
                    visible: row.ev !== null
                    radius: Tokens.rounding.medium
                    color: Colours.tPalette.m3surfaceContainerHigh

                    StateLayer {
                        radius: parent.radius
                        color: Colours.palette.m3onSurface
                        onClicked: root.openOn(new Date(row.ev.start))
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Tokens.padding.small
                        anchors.rightMargin: Tokens.padding.medium
                        spacing: Tokens.spacing.small

                        // Date pill
                        StyledRect {
                            // Same width for every pill so the titles line up
                            implicitWidth: Math.max(pillMetrics.width, pill.implicitWidth) + Tokens.padding.medium * 2
                            implicitHeight: pill.implicitHeight + Tokens.padding.extraSmall * 2
                            radius: Tokens.rounding.full
                            color: row.ev && root.dayLabel(new Date(row.ev.start)) === Tr.tr("Today") ? Colours.palette.m3primaryContainer : Colours.palette.m3secondaryContainer

                            StyledText {
                                id: pill

                                anchors.centerIn: parent
                                text: row.ev ? root.dayLabel(new Date(row.ev.start)) : ""
                                color: row.ev && root.dayLabel(new Date(row.ev.start)) === Tr.tr("Today") ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSecondaryContainer
                                font: Tokens.font.label.medium
                            }
                        }

                        StyledRect {
                            implicitWidth: 3
                            Layout.preferredHeight: 20
                            radius: Tokens.rounding.full
                            color: row.ev?.colour ?? "transparent"
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: row.ev?.title ?? ""
                            elide: Text.ElideRight
                            color: Colours.palette.m3onSurface
                            font: Tokens.font.body.small
                        }

                        StyledText {
                            text: row.ev ? root.timeLabel(row.ev) : ""
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.body.small
                        }
                    }
                }
            }
        }
    }
}
