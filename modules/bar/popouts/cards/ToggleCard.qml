import Caelestia.I18n

// A card that is a switch
Card {
    id: root

    required property string icon
    required property string title
    property string subtitle: active ? Tr.trCtx("On", "toggle state") : Tr.trCtx("Off", "toggle state")

    clickable: true

    CardHead {
        icon: root.icon
        title: root.title
        subtitle: root.subtitle
        active: root.active
    }
}
