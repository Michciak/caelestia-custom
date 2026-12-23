pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import M3Shapes
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

// Month grid with: current week highlighted, today as a filled shape,
// optional selected day, and coloured dots for days with calendar events.
ColumnLayout {
    id: root

    // First day of the shown month
    property date month: new Date(new Date().getFullYear(), new Date().getMonth(), 1)
    // Selected day (dashboard); in the popout it simply follows today
    property date selected: new Date()
    property bool large: false
    property bool interactive: true

    readonly property var locale: Qt.locale("en_GB") // English names, weeks start on Monday
    readonly property real cellSize: large ? 44 : 30
    property date today: new Date()

    signal dayClicked(date day)

    function sameDay(a: date, b: date): bool {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    function shiftMonth(delta: int): void {
        month = new Date(month.getFullYear(), month.getMonth() + delta, 1);
    }

    function goToday(): void {
        const now = new Date();
        month = new Date(now.getFullYear(), now.getMonth(), 1);
        selected = now;
        dayClicked(now);
    }

    spacing: Tokens.spacing.extraSmall

    // Keep "today" correct across midnight
    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: {
            const now = new Date();
            if (!root.sameDay(now, root.today))
                root.today = now;
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.extraSmall

        IconButton {
            visible: root.interactive
            isRound: true
            icon: "chevron_left"
            type: IconButton.Text
            font: Tokens.font.icon.builders.small.weight(Font.Bold).build()
            padding: Tokens.padding.small
            onClicked: root.shiftMonth(-1)
        }

        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: root.interactive ? Text.AlignHCenter : Text.AlignLeft
            leftPadding: root.interactive ? 0 : Tokens.padding.small
            text: root.locale.standaloneMonthName(root.month.getMonth(), Locale.LongFormat) + " " + root.month.getFullYear()
            color: Colours.palette.m3primary
            font: (root.large ? Tokens.font.title.builders.medium : Tokens.font.title.builders.small).capitalisation(Font.Capitalize).build()
        }

        IconButton {
            visible: root.interactive && (root.month.getMonth() !== root.today.getMonth() || root.month.getFullYear() !== root.today.getFullYear())
            isRound: true
            icon: "today"
            type: IconButton.Text
            font: Tokens.font.icon.builders.small.build()
            padding: Tokens.padding.small
            onClicked: root.goToday()
        }

        IconButton {
            visible: root.interactive
            isRound: true
            icon: "chevron_right"
            type: IconButton.Text
            font: Tokens.font.icon.builders.small.weight(Font.Bold).build()
            padding: Tokens.padding.small
            onClicked: root.shiftMonth(1)
        }
    }

    DayOfWeekRow {
        Layout.fillWidth: true
        locale: root.locale

        delegate: StyledText {
            required property var model

            horizontalAlignment: Text.AlignHCenter
            text: model.shortName
            font: Tokens.font.body.builders.small.weight(Font.Medium).build()
            color: (model.day === 0 || model.day === 6) ? Colours.palette.m3tertiary : Colours.palette.m3onSurfaceVariant
        }
    }

    Item {
        Layout.fillWidth: true
        implicitWidth: root.cellSize * 7 + grid.spacing * 6
        implicitHeight: grid.implicitHeight

        // Highlight for the week containing the selected day (today by default)
        StyledRect {
            readonly property Item anchorItem: grid.contentItem.children.find(c => c.model && root.sameDay(c.model.date, root.selected)) ?? null

            visible: anchorItem !== null
            x: 0
            y: anchorItem ? anchorItem.y : 0
            width: parent.width
            height: anchorItem ? anchorItem.height : 0
            radius: Tokens.rounding.full
            color: Qt.alpha(Colours.palette.m3secondaryContainer, 0.55)

            Behavior on y {
                Anim {}
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            enabled: root.interactive
            onWheel: event => root.shiftMonth(event.angleDelta.y > 0 ? -1 : 1)
        }

        MonthGrid {
            id: grid

            anchors.fill: parent
            month: root.month.getMonth()
            year: root.month.getFullYear()
            locale: root.locale
            spacing: root.large ? 4 : 2

            delegate: Item {
                id: day

                required property var model

                readonly property bool isToday: root.sameDay(model.date, root.today)
                readonly property bool isSelected: root.interactive && root.sameDay(model.date, root.selected) && !isToday
                readonly property bool inMonth: model.month === grid.month
                readonly property var dots: Calendar.coloursOn(model.date, 3)

                implicitWidth: root.cellSize
                implicitHeight: root.cellSize

                MaterialShape {
                    anchors.centerIn: parent
                    visible: day.isToday
                    implicitSize: root.cellSize
                    shape: MaterialShape.Sunny
                    color: Colours.palette.m3primary
                }

                StyledRect {
                    anchors.centerIn: parent
                    visible: day.isSelected
                    implicitWidth: root.cellSize - 2
                    implicitHeight: root.cellSize - 2
                    radius: Tokens.rounding.full
                    color: Colours.palette.m3secondaryContainer
                }

                StateLayer {
                    visible: root.interactive
                    radius: Tokens.rounding.full
                    color: Colours.palette.m3onSurface
                    onClicked: {
                        root.selected = day.model.date;
                        if (!day.inMonth)
                            root.month = new Date(day.model.date.getFullYear(), day.model.date.getMonth(), 1);
                        root.dayClicked(day.model.date);
                    }
                }

                StyledText {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: day.dots.length > 0 ? -2 : 0
                    text: day.model.day
                    font: (root.large ? Tokens.font.body.builders.medium : Tokens.font.body.builders.small).weight(day.isToday ? Font.Bold : Font.Normal).build()
                    opacity: day.inMonth || day.isToday ? 1 : 0.4
                    color: {
                        if (day.isToday)
                            return Colours.palette.m3onPrimary;
                        if (day.isSelected)
                            return Colours.palette.m3onSecondaryContainer;
                        const dow = day.model.date.getDay();
                        return (dow === 0 || dow === 6) ? Colours.palette.m3tertiary : Colours.palette.m3onSurface;
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: root.large ? 5 : 3
                    spacing: 2

                    Repeater {
                        model: day.dots

                        StyledRect {
                            required property string modelData

                            implicitWidth: root.large ? 5 : 4
                            implicitHeight: implicitWidth
                            radius: Tokens.rounding.full
                            color: day.isToday ? Colours.palette.m3onPrimary : modelData
                        }
                    }
                }
            }
        }
    }
}
