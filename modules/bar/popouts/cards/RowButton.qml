import QtQuick
import Caelestia.Config
import qs.components
import qs.components.controls

// A button at the end of a row, as big as the icon at its start
IconButton {
    property bool shown: true

    implicitHeight: 40
    type: IconButton.Text
    isRound: true
    font: Tokens.font.icon.small

    enabled: shown
    visible: opacity > 0
    opacity: shown ? 1 : 0
    scale: shown ? 1 : 0.5

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    Behavior on scale {
        Anim {
            type: Anim.FastSpatial
        }
    }
}
