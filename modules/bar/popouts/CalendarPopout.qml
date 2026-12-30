import QtQuick
import Caelestia.Config
import qs.services
import qs.modules.bar.popouts.cards
import qs.modules.calendar

// Month grid shown when hovering the bar clock. Click opens the dashboard Calendar tab.
Card {
    id: root

    required property PopoutState popouts

    implicitWidth: Tokens.sizes.bar.trayMenuWidth
    clickable: true
    onClicked: {
        root.popouts.hasCurrent = false;
        Calendar.openDashboard("calendar");
    }

    CardHead {
        icon: "calendar_month"
        title: month.title
        opens: true
    }

    MonthView {
        id: month

        interactive: false
        trimRows: true
    }
}
