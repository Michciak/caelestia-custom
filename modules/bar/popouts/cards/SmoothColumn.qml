pragma ComponentBehavior: Bound

import QtQuick
import qs.components

// A column that things come to, leave and grow in without a jump. What has `shown` set to false folds away, together
// with the gap above it. implicitHeight is the height it gets to in the end, so what is around it can go there at the
// same time instead of chasing it
Item {
    id: root

    default property list<QtObject> content
    property real spacing

    readonly property list<Item> items: content.filter(c => c instanceof Item)
    readonly property int first: items.findIndex(isShown)
    // Nothing moves while it is still being put together
    property bool settled

    function isShown(item: Item): bool {
        return item.shown ?? true; // qmllint disable missing-property
    }

    implicitHeight: items.reduce((height, item) => isShown(item) ? height + item.implicitHeight + spacing : height, 0) - (first >= 0 ? spacing : 0)

    Timer {
        running: true
        interval: 100
        onTriggered: root.settled = true
    }

    Column {
        Repeater {
            model: root.items

            Item {
                id: slot

                required property Item modelData
                required property int index

                readonly property bool shown: root.isShown(modelData)
                readonly property real gap: index > root.first ? root.spacing : 0
                property real size: shown ? modelData.implicitHeight + gap : 0

                width: root.width
                height: Math.max(0, size)
                visible: height > 0
                opacity: shown ? 1 : 0
                clip: resize.running

                Component.onCompleted: {
                    modelData.parent = slot;
                    modelData.width = Qt.binding(() => slot.width);
                    modelData.height = Qt.binding(() => Math.max(0, slot.height - slot.gap));
                    modelData.y = Qt.binding(() => slot.gap);
                }

                Behavior on size {
                    enabled: root.settled

                    Anim {
                        id: resize
                    }
                }

                Behavior on opacity {
                    enabled: root.settled

                    Anim {
                        type: Anim.DefaultEffects
                    }
                }
            }
        }
    }
}
