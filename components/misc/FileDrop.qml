import QtQuick
import qs.services

// Takes files dragged in from other windows. Shelf.hovering keeps count of the ones with a drag over them, which is
// what the drawers go by to stay open during it.
DropArea {
    id: root

    property bool counted

    signal filesDropped(urls: var)

    function count(): void {
        if (counted === containsDrag)
            return;
        counted = containsDrag;
        Shelf.hovering += counted ? 1 : -1;
    }

    keys: ["text/uri-list"]
    onContainsDragChanged: count()
    onDropped: event => {
        const urls = [...event.urls].filter(u => u.toString().startsWith("file:"));
        if (urls.length === 0)
            return;
        event.accept(Qt.CopyAction);
        root.filesDropped(urls);
    }
    Component.onDestruction: {
        if (counted)
            Shelf.hovering--;
    }
}
