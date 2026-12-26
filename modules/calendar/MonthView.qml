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
// When interactive, clicking the title switches to a month picker, then a year picker.
ColumnLayout {
    id: root

    // First day of the shown month
    property date month: new Date(new Date().getFullYear(), new Date().getMonth(), 1)
    // Selected day (dashboard); in the popout it simply follows today
    property date selected: new Date()
    property bool large: false
    property bool interactive: true
    // Hide trailing rows that only contain next month's days (the grid always has 6)
    property bool trimRows: false
    // Rows the shown month actually needs (weeks start on Monday)
    readonly property int neededRows: {
        const first = new Date(month.getFullYear(), month.getMonth(), 1);
        const offset = (first.getDay() + 6) % 7;
        const days = new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate();
        return Math.ceil((offset + days) / 7);
    }

    // "days" | "months" | "years"
    property string mode: "days"
    // First year of the 12-year page in the year picker
    property int yearPageStart: month.getFullYear() - 4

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

    // One step back/forward in whatever view is shown
    function step(delta: int): void {
        if (mode === "days")
            shiftMonth(delta);
        else if (mode === "months")
            shiftMonth(delta * 12);
        else
            yearPageStart += delta * 12;
    }

    function goToday(): void {
        const now = new Date();
        month = new Date(now.getFullYear(), now.getMonth(), 1);
        selected = now;
        mode = "days";
        dayClicked(now);
    }

    function zoomOut(): void {
        if (mode === "days") {
            mode = "months";
        } else if (mode === "months") {
            yearPageStart = month.getFullYear() - 4;
            mode = "years";
        }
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
            onClicked: root.step(-1)
        }

        // Title: click to zoom out (days -> months -> years)
        Item {
            Layout.fillWidth: true
            implicitHeight: title.implicitHeight + Tokens.padding.extraSmall * 2

            StateLayer {
                visible: root.interactive && root.mode !== "years"
                radius: Tokens.rounding.full
                color: Colours.palette.m3primary
                onClicked: root.zoomOut()
            }

            RowLayout {
                anchors.centerIn: root.interactive ? parent : undefined
                anchors.left: root.interactive ? undefined : parent.left
                anchors.leftMargin: root.interactive ? 0 : Tokens.padding.small
                anchors.verticalCenter: parent.verticalCenter
                spacing: Tokens.spacing.extraSmall

                StyledText {
                    id: title

                    text: {
                        if (root.mode === "months")
                            return `${root.month.getFullYear()}`;
                        if (root.mode === "years")
                            return `${root.yearPageStart} – ${root.yearPageStart + 11}`;
                        return root.locale.standaloneMonthName(root.month.getMonth(), Locale.LongFormat) + " " + root.month.getFullYear();
                    }
                    color: Colours.palette.m3primary
                    font: (root.large ? Tokens.font.title.builders.medium : Tokens.font.title.builders.small).capitalisation(Font.Capitalize).build()
                }

                MaterialIcon {
                    visible: root.interactive && root.mode !== "years"
                    text: "arrow_drop_down"
                    color: Colours.palette.m3primary
                }
            }
        }

        IconButton {
            visible: root.interactive && (root.mode !== "days" || root.month.getMonth() !== root.today.getMonth() || root.month.getFullYear() !== root.today.getFullYear())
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
            onClicked: root.step(1)
        }
    }

    DayOfWeekRow {
        Layout.fillWidth: true
        locale: root.locale
        opacity: root.mode === "days" ? 1 : 0

        delegate: StyledText {
            required property var model

            horizontalAlignment: Text.AlignHCenter
            text: model.shortName
            font: Tokens.font.body.builders.small.weight(Font.Medium).build()
            color: (model.day === 0 || model.day === 6) ? Colours.palette.m3tertiary : Colours.palette.m3onSurfaceVariant
        }

        Behavior on opacity {
            Anim {}
        }
    }

    Item {
        id: body

        Layout.fillWidth: true
        implicitWidth: root.cellSize * 7 + grid.spacing * 6
        implicitHeight: root.trimRows && root.mode === "days" ? root.neededRows * root.cellSize + (root.neededRows - 1) * grid.spacing : grid.implicitHeight
        clip: root.trimRows

        // Vertical scroll only (horizontal is left to the dashboard's tab swipe),
        // accumulated so a touchpad needs a deliberate movement per step.
        MouseArea {
            property real acc
            property double lastStep

            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            enabled: root.interactive
            onWheel: event => {
                const dy = event.angleDelta.y;
                if (Math.abs(event.angleDelta.x) >= Math.abs(dy)) {
                    event.accepted = false;
                    return;
                }
                const now = Date.now();
                if (now - lastStep < 250) // let one gesture settle before the next step
                    return;
                acc += dy;
                if (Math.abs(acc) >= 240) {
                    root.step(acc > 0 ? -1 : 1);
                    acc = 0;
                    lastStep = now;
                }
            }
            onExited: acc = 0
        }

        // ---------- Days ----------
        Item {
            anchors.fill: parent
            visible: opacity > 0
            opacity: root.mode === "days" ? 1 : 0
            scale: root.mode === "days" ? 1 : 0.92

            Behavior on opacity {
                Anim {}
            }
            Behavior on scale {
                Anim {}
            }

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

            MonthGrid {
                id: grid

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: implicitHeight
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
                            // Copy the date first: switching the month redraws the grid, and this
                            // cell then shows a different day (1 Jan in December's view = 29 Jan in January's)
                            const d = new Date(day.model.date);
                            root.selected = d;
                            if (!day.inMonth)
                                root.month = new Date(d.getFullYear(), d.getMonth(), 1);
                            root.dayClicked(d);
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

        // ---------- Months / years (3 x 4 pickers) ----------
        Picker {
            active: root.mode === "months"
            labels: [...Array(12).keys()].map(m => root.locale.standaloneMonthName(m, Locale.ShortFormat))
            isCurrent: i => i === root.today.getMonth() && root.month.getFullYear() === root.today.getFullYear()
            isChosen: i => i === root.month.getMonth()
            onPicked: i => {
                root.month = new Date(root.month.getFullYear(), i, 1);
                root.mode = "days";
            }
        }

        Picker {
            active: root.mode === "years"
            labels: [...Array(12).keys()].map(i => `${root.yearPageStart + i}`)
            isCurrent: i => root.yearPageStart + i === root.today.getFullYear()
            isChosen: i => root.yearPageStart + i === root.month.getFullYear()
            onPicked: i => {
                root.month = new Date(root.yearPageStart + i, root.month.getMonth(), 1);
                root.mode = "months";
            }
        }
    }

    component Picker: Grid {
        id: picker

        required property bool active
        required property var labels
        required property var isCurrent
        required property var isChosen

        signal picked(int index)

        anchors.fill: parent
        columns: 3
        rowSpacing: Tokens.spacing.small
        columnSpacing: Tokens.spacing.small
        visible: opacity > 0
        opacity: active ? 1 : 0
        scale: active ? 1 : 1.08

        Behavior on opacity {
            Anim {}
        }
        Behavior on scale {
            Anim {}
        }

        Repeater {
            model: picker.labels

            StyledRect {
                id: cell

                required property int index
                required property string modelData
                readonly property bool current: picker.isCurrent(index)
                readonly property bool chosen: picker.isChosen(index)

                width: (picker.width - picker.columnSpacing * 2) / 3
                height: (picker.height - picker.rowSpacing * 3) / 4
                radius: Tokens.rounding.full
                color: current ? Colours.palette.m3primary : chosen ? Colours.palette.m3secondaryContainer : "transparent"

                StateLayer {
                    radius: cell.radius
                    color: cell.current ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                    onClicked: picker.picked(cell.index)
                }

                StyledText {
                    anchors.centerIn: parent
                    text: cell.modelData
                    font: (root.large ? Tokens.font.body.builders.medium : Tokens.font.body.builders.small).weight(cell.current || cell.chosen ? Font.DemiBold : Font.Normal).build()
                    color: cell.current ? Colours.palette.m3onPrimary : cell.chosen ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurface
                }
            }
        }
    }
}
