import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.utils

// Compact weather tab: location + sun, current temperature, a column of stats, then 7 forecast tiles.
Item {
    id: root

    implicitWidth: layout.implicitWidth
    implicitHeight: layout.implicitHeight
    Component.onCompleted: Weather.reload()

    ColumnLayout {
        id: layout

        anchors.fill: parent
        spacing: Tokens.spacing.medium

        // ---------- Current conditions: location + sun | now | feels like, humidity, wind ----------
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            // Left column: location card above a sunrise/sunset card
            ColumnLayout {
                Layout.fillWidth: false
                Layout.fillHeight: true
                spacing: Tokens.spacing.small

                Card {
                    Layout.fillWidth: true
                    implicitWidth: placeCol.implicitWidth + Tokens.padding.large * 2
                    implicitHeight: placeCol.implicitHeight + Tokens.padding.medium * 2

                    ColumnLayout {
                        id: placeCol

                        anchors.fill: parent
                        anchors.margins: Tokens.padding.medium
                        anchors.leftMargin: Tokens.padding.large
                        spacing: 0

                        StyledText {
                            Layout.fillWidth: true
                            text: Weather.city || Tr.tr("Loading...")
                            elide: Text.ElideRight
                            font: Tokens.font.title.builders.large.weight(Font.DemiBold).build()
                            color: Colours.palette.m3onSurface
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: Tr.formatDateTime(new Date(), "dddd, MMMM d")
                            elide: Text.ElideRight
                            font: Tokens.font.body.medium
                            color: Colours.palette.m3onSurfaceVariant
                        }
                    }
                }

                Card {
                    Layout.fillWidth: true
                    implicitWidth: sunRow.implicitWidth + Tokens.padding.large * 2
                    implicitHeight: sunRow.implicitHeight + Tokens.padding.medium * 2

                    RowLayout {
                        id: sunRow

                        anchors.fill: parent
                        anchors.margins: Tokens.padding.medium
                        anchors.leftMargin: Tokens.padding.large
                        spacing: Tokens.spacing.large

                        StatContent {
                            Layout.fillWidth: true
                            icon: "wb_twilight"
                            label: Tr.tr("Sunrise")
                            value: Weather.sunrise
                            colour: Colours.palette.m3tertiary
                        }

                        StatContent {
                            Layout.fillWidth: true
                            icon: "bedtime"
                            label: Tr.tr("Sunset")
                            value: Weather.sunset
                            colour: Colours.palette.m3tertiary
                        }
                    }
                }
            }

            // Current temperature: icon, temperature and description stacked and centred
            Card {
                Layout.fillWidth: true
                implicitWidth: nowCol.implicitWidth + Tokens.padding.large * 2
                implicitHeight: nowCol.implicitHeight + Tokens.padding.medium * 2

                ColumnLayout {
                    id: nowCol

                    anchors.centerIn: parent
                    spacing: 0

                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: Weather.icon
                        fontStyle: Tokens.font.icon.builders.extraLarge.scale(1.4).build()
                        color: Colours.palette.m3secondary
                        animate: true
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Weather.temp
                        font: Tokens.font.headline.builders.small.weight(Font.DemiBold).build()
                        color: Colours.palette.m3primary
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Weather.description
                        font: Tokens.font.body.medium
                        color: Colours.palette.m3onSurfaceVariant
                    }
                }
            }

            // Feels like, humidity and wind stacked in one column
            Card {
                Layout.preferredWidth: statsCol.implicitWidth + Tokens.padding.large + Tokens.padding.medium
                implicitHeight: statsCol.implicitHeight + Tokens.padding.medium * 2

                ColumnLayout {
                    id: statsCol

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.medium
                    anchors.leftMargin: Tokens.padding.large
                    spacing: Tokens.spacing.extraSmall

                    StatContent {
                        Layout.fillHeight: true
                        icon: "thermostat"
                        label: Tr.trCtx("Feels like", "apparent temperature")
                        value: Weather.feelsLike
                        colour: Colours.palette.m3primary
                    }

                    StatContent {
                        Layout.fillHeight: true
                        icon: "water_drop"
                        label: Tr.tr("Humidity")
                        value: Strings.percent(Weather.humidity)
                        colour: Colours.palette.m3secondary
                    }

                    StatContent {
                        Layout.fillHeight: true
                        icon: "air"
                        label: Tr.tr("Wind")
                        value: Weather.windSpeed ? Tr.tr("%1 km/h").arg(Weather.windSpeed) : "--"
                        colour: Colours.palette.m3tertiary
                    }
                }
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
                    implicitWidth: 96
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
                            font: Tokens.font.title.builders.small.weight(Font.DemiBold).build()
                            color: Colours.palette.m3primary
                        }

                        StyledText {
                            Layout.topMargin: -Tokens.spacing.extraSmall
                            Layout.alignment: Qt.AlignHCenter
                            text: Tr.formatDateTime(new Date(day.modelData.date), "MMM d")
                            font: Tokens.font.body.medium
                            opacity: 0.7
                            color: Colours.palette.m3onSurfaceVariant
                        }

                        MaterialIcon {
                            Layout.alignment: Qt.AlignHCenter
                            text: day.modelData.icon
                            fontStyle: Tokens.font.icon.extraLarge
                            color: Colours.palette.m3secondary
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: {
                                const min = Weather.formatTemp(day.modelData.minTempC, true);
                                const max = Weather.formatTemp(day.modelData.maxTempC, true);
                                return Tr.trCtx("%1 / %2", "min/max temperature").arg(min).arg(max);
                            }
                            font: Tokens.font.body.builders.medium.weight(Font.DemiBold).build()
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

    component Divider: StyledRect {
        Layout.fillHeight: true
        Layout.topMargin: Tokens.padding.extraSmall
        Layout.bottomMargin: Tokens.padding.extraSmall
        implicitWidth: 1
        color: Colours.palette.m3outlineVariant
    }

    // Icon with a label above its value; no background (sits inside a Card)
    component StatContent: RowLayout {
        id: stat

        property string icon
        property string label
        property string value
        property color colour

        spacing: Tokens.spacing.small

        MaterialIcon {
            text: stat.icon
            color: stat.colour
            fontStyle: Tokens.font.icon.large
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                text: stat.label
                font: Tokens.font.body.small
                color: Colours.palette.m3onSurfaceVariant
            }

            StyledText {
                Layout.fillWidth: true
                text: stat.value
                elide: Text.ElideRight
                font: Tokens.font.body.builders.medium.weight(Font.DemiBold).build()
                color: Colours.palette.m3onSurface
            }
        }
    }
}
