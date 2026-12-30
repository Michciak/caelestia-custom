import QtQuick
import qs.components

// A menu sliding in over the one before it. Quick, as clicks are lost until it is done
Transition {
    id: root

    required property int side // Where it comes from: 1 is the right, -1 the left

    Anim {
        property: "opacity"
        type: Anim.DefaultEffects
        from: 0
        to: 1
    }
    Anim {
        property: "x"
        type: Anim.DefaultEffects
        from: root.side * 48
        to: 0
    }
}
