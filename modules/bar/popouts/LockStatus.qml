import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.services
import qs.modules.bar.popouts.cards

RowLayout {
    width: 300
    spacing: Tokens.spacing.medium

    Card {
        CardHead {
            icon: "keyboard_capslock_badge"
            title: Tr.tr("Caps lock")
            subtitle: Hypr.capsLock ? Tr.trCtx("On", "caps or num lock") : Tr.trCtx("Off", "caps or num lock")
            active: Hypr.capsLock
        }
    }

    Card {
        CardHead {
            icon: "looks_one"
            title: Tr.tr("Num lock")
            subtitle: Hypr.numLock ? Tr.trCtx("On", "caps or num lock") : Tr.trCtx("Off", "caps or num lock")
            active: Hypr.numLock
        }
    }
}
