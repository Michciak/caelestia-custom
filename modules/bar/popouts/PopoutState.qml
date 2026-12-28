import QtQuick

QtObject {
    property string currentName
    property bool hasCurrent
    // Workspace the layout menu is for
    property string workspace

    signal detachRequested(mode: string)
}
