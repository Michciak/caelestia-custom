import QtQuick
import Caelestia.Config
import qs.components

// The cards a popout is made of. All as wide, so going from one icon of the bar to the next only changes the height
Item {
    id: root

    default property alias content: column.content
    property alias spacing: column.spacing

    implicitWidth: 390
    implicitHeight: column.implicitHeight

    // As tall as the popout around it at any moment, for the cards to hold on to its top edge
    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: root.implicitHeight

        Behavior on height {
            enabled: column.settled

            Anim {}
        }

        SmoothColumn {
            id: column

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Tokens.spacing.medium
        }
    }
}
