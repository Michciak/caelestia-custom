import QtQuick

// A two-finger touchpad swipe along one axis, reported once for every `threshold` it covers
WheelHandler {
    id: root

    property real threshold: 50
    property real distance

    signal swiped(direction: int)

    acceptedDevices: PointerDevice.TouchPad
    target: null

    onWheel: event => {
        const axis = orientation === Qt.Horizontal ? "x" : "y";
        distance += event.pixelDelta[axis] || event.angleDelta[axis];
        event.accepted = true;

        if (Math.abs(distance) >= threshold) {
            const direction = Math.sign(distance);
            distance = 0;
            root.swiped(direction);
        }
    }
    onActiveChanged: {
        if (!active)
            distance = 0;
    }
}
