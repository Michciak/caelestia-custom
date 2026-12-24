import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.utils

// Compact weather tab: a row of small cards (city, now, stats) above 7 forecast tiles.
Item {
    id: root

    implicitWidth: layout.implicitWidth
    implicitHeight: layout.implicitHeight
    Component.onCompleted: Weather.reload()

    ColumnLayout {
        id: layout

        anchors.fill: parent
        spacing: Tokens.spacing.medium

        // ---------- Current conditions: each piece in its own card ----------
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            // City and date
            Card {
                Layout.preferredWidth: 120
                implicitHeight: cityCol.implicitHeight + Tokens.padding.medium * 2

                ColumnLayout {
                    id: cityCol

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.medium
                    anchors.leftMargin: Tokens.padding.large
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        text: Weather.city || Tr.tr("Loading...")
                        elide: Text.ElideRight
                        font: Tokens.font.body.builders.large.weight(Font.DemiBold).build()
                        color: Colours.palette.m3onSurface
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: Tr.formatDateTime(new Date(), "ddd, MMM d")
                        elide: Text.ElideRight
                        font: Tokens.font.body.small
                        color: Colours.palette.m3onSurfaceVariant
                    }
                }
            }

            // Current temperature
            Card {
                Layout.preferredWidth: 125
                implicitHeight: nowRow.implicitHeight + Tokens.padding.medium * 2

                RowLayout {
                    id: nowRow

                    anchors.centerIn: parent
                    spacing: Tokens.spacing.small

                    MaterialIcon {
                        text: Weather.icon
                        fontStyle: Tokens.font.icon.large
                        color: Colours.palette.m3secondary
                        animate: true
                    }

                    ColumnLayout {
                        spacing: 0

                        StyledText {
                            text: Weather.temp
                            font: Tokens.font.body.builders.large.weight(Font.DemiBold).build()
                            color: Colours.palette.m3primary
                        }

                        StyledText {
                            text: Weather.description
                            font: Tokens.font.label.small
                            color: Colours.palette.m3onSurfaceVariant
                        }
                    }
                }
            }

            Stat {
                icon: "water_drop"
                label: Tr.tr("Humidity")
                value: Strings.percent(Weather.humidity)
                colour: Colours.palette.m3secondary
            }
            Stat {
                icon: "thermostat"
                label: Tr.trCtx("Feels like", "apparent temperature")
                value: Weather.feelsLike
                colour: Colours.palette.m3primary
            }
            Stat {
                icon: "air"
                label: Tr.tr("Wind")
                value: Weather.windSpeed ? Tr.tr("%1 km/h").arg(Weather.windSpeed) : "--"
                colour: Colours.palette.m3tertiary
            }
            Stat {
                icon: "wb_twilight"
                label: Tr.tr("Sun")
                value: `${Weather.sunrise}–${Weather.sunset}`
                colour: Colours.palette.m3tertiary
            }
        }

        // ---------- 7-day forecast tiles ----------
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            Repeater {
                model: Weather.forecast

                StyledRect {
                    id: day

                    required property int index
                    required property var modelData

                    Layout.fillWidth: true
                    implicitWidth: 80
                    implicitHeight: dayCol.implicitHeight + Tokens.padding.medium * 2
                    radius: Tokens.rounding.large
                    color: Colours.tPalette.m3surfaceContainer

                    ColumnLayout {
                        id: dayCol

                        anchors.centerIn: parent
                        spacing: Tokens.spacing.extraSmall

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: day.index === 0 ? Tr.trCtx("Today", "forecast column") : Tr.formatDateTime(new Date(day.modelData.date), "ddd")
                            font: Tokens.font.body.builders.medium.weight(Font.DemiBold).build()
                            color: Colours.palette.m3primary
                        }

                        StyledText {
                            Layout.topMargin: -Tokens.spacing.extraSmall
                            Layout.alignment: Qt.AlignHCenter
                            text: Tr.formatDateTime(new Date(day.modelData.date), "MMM d")
                            font: Tokens.font.body.small
                            opacity: 0.7
                            color: Colours.palette.m3onSurfaceVariant
                        }

                        MaterialIcon {
                            Layout.alignment: Qt.AlignHCenter
                            text: day.modelData.icon
                            fontStyle: Tokens.font.icon.large
                            color: Colours.palette.m3secondary
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: {
                                const min = Weather.formatTemp(day.modelData.minTempC, true);
                                const max = Weather.formatTemp(day.modelData.maxTempC, true);
                                return Tr.trCtx("%1 / %2", "min/max temperature").arg(min).arg(max);
                            }
                            font: Tokens.font.body.builders.small.weight(Font.DemiBold).build()
                            color: Colours.palette.m3tertiary
                        }
                    }
                }
            }
        }
    }

    component Card: StyledRect {
        Layout.fillHeight: true
        radius: Tokens.rounding.large
        color: Colours.tPalette.m3surfaceContainer
    }

    component Stat: StyledRect {
        id: stat

        property string icon
        property string label
        property string value
        property color colour

        Layout.fillWidth: true
        Layout.fillHeight: true
        implicitWidth: statRow.implicitWidth + Tokens.padding.small * 2
        implicitHeight: statRow.implicitHeight + Tokens.padding.medium * 2
        radius: Tokens.rounding.large
        color: Colours.tPalette.m3surfaceContainer

        RowLayout {
            id: statRow

            anchors.fill: parent
            anchors.leftMargin: Tokens.padding.small
            anchors.rightMargin: Tokens.padding.small
            spacing: Tokens.spacing.extraSmall

            MaterialIcon {
                text: stat.icon
                color: stat.colour
                fontStyle: Tokens.font.icon.medium
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    text: stat.label
                    font: Tokens.font.label.small
                    color: Colours.palette.m3onSurfaceVariant
                }

                StyledText {
                    Layout.fillWidth: true
                    text: stat.value
                    elide: Text.ElideRight
                    font: Tokens.font.body.builders.small.weight(Font.DemiBold).build()
                    color: Colours.palette.m3onSurface
                }
            }
        }
    }
}
