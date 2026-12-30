import QtQuick
import qs.components

// The other half of MenuEnter.qml
Transition {
    id: root

    required property int side // Where it goes

    Anim {
        property: "opacity"
        type: Anim.DefaultEffects
        to: 0
    }
    Anim {
        property: "x"
        type: Anim.DefaultEffects
        to: root.side * 48
    }
}
