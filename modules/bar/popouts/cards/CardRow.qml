import QtQuick
import Caelestia.Config
import Caelestia.Scheme
import qs.components

// A row of a CardList, filled when it is the one in use. What is put inside goes at its end
Item {
    id: root

    default property alias content: head.data
    required property string icon
    required property string title
    property alias subtitle: head.subtitle
    property alias subtitleColour: head.subtitleColour
    property bool active
    property alias busy: head.busy
    property alias clickable: layer.enabled

    signal clicked

    width: ListView.view?.width ?? 0
    implicitHeight: head.implicitHeight

    // The opacity of the row itself is for when it comes and goes
    StyledRect {
        anchors.fill: parent
        radius: Tokens.rounding.full
        color: Qt.alpha(Colours.palette.secondaryContainer, root.active ? 1 : 0)
        opacity: (root.ListView.view?.parent as CardList)?.opacityAt(root.y) ?? 1

        StateLayer {
            id: layer

            onClicked: root.clicked()
        }

        CardHead {
            id: head

            anchors.left: parent.left
            anchors.right: parent.right
            icon: root.icon
            title: root.title
            active: root.active
        }
    }
}
