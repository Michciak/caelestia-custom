pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services
import qs.modules.calendar

// Month grid shown when hovering the bar clock. Click opens the dashboard Calendar tab.
Item {
    id: root

    required property PopoutState popouts

    implicitWidth: month.implicitWidth
    implicitHeight: month.implicitHeight

    MonthView {
        id: month

        anchors.fill: parent
        interactive: false
        trimRows: true
    }

    StateLayer {
        anchors.margins: -Tokens.padding.small
        radius: Tokens.rounding.large
        color: Colours.palette.onSurface
        onClicked: {
            root.popouts.hasCurrent = false;
            Calendar.openDashboard("calendar");
        }
    }
}
