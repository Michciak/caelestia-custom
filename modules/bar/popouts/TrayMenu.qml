pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.modules.bar.popouts.cards

StackView {
    id: root

    required property PopoutState popouts
    required property QsMenuHandle trayItem

    // As tall as the popout around it at any moment, for the menus to hold on to its top edge
    property real shownHeight: implicitHeight

    implicitWidth: (currentItem as SubMenu)?.hasChildren ? currentItem.implicitWidth : -Tokens.padding.large * 2
    implicitHeight: (currentItem as SubMenu)?.hasChildren ? currentItem.implicitHeight : -Tokens.padding.large * 2

    initialItem: SubMenu {
        handle: root.trayItem
    }

    // A submenu comes from the right and goes back there
    pushEnter: MenuEnter {
        side: 1
    }
    pushExit: MenuExit {
        side: -1
    }
    popEnter: MenuEnter {
        side: -1
    }
    popExit: MenuExit {
        side: 1
    }

    Behavior on shownHeight {
        Anim {}
    }

    Component {
        id: subMenuComp

        SubMenu {}
    }

    component SubMenu: Column {
        id: menu

        required property QsMenuHandle handle
        // What is between two separators goes in a card of its own
        readonly property var groups: {
            const groups = [[]];
            for (const entry of menuOpener.children.values) {
                if (entry.isSeparator)
                    groups.push([]);
                else
                    groups[groups.length - 1].push(entry);
            }
            return groups.filter(g => g.length > 0);
        }
        readonly property bool hasChildren: groups.length > 0
        property bool isSubMenu

        spacing: Tokens.spacing.medium
        transform: Translate {
            y: (root.height - root.shownHeight) / 2
        }

        StackView.onRemoved: destroy()

        QsMenuOpener {
            id: menuOpener

            menu: menu.handle
        }

        Repeater {
            model: menu.groups

            Card {
                id: group

                required property var modelData

                width: Tokens.sizes.bar.trayMenuWidth

                Column {
                    Repeater {
                        model: group.modelData

                        MenuRow {
                            onClicked: {
                                const entry = modelData;
                                if (entry.hasChildren)
                                    root.push(subMenuComp.createObject(null, {
                                        handle: entry,
                                        isSubMenu: true
                                    }));
                                else {
                                    entry.triggered();
                                    root.popouts.hasCurrent = false;
                                }
                            }
                        }
                    }
                }
            }
        }

        Card {
            width: Tokens.sizes.bar.trayMenuWidth
            visible: menu.isSubMenu
            clickable: true
            onClicked: root.pop()

            CardHead {
                icon: "chevron_left"
                title: Tr.trCtx("Back", "button")
            }
        }
    }
}
