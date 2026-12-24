import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.utils

// Compact weather tab: one wide current-conditions card above a row of 7 forecast tiles.
Item {
    id: root

    implicitWidth: layout.implicitWidth
    implicitHeight: layout.implicitHeight
    Component.onCompleted: Weather.reload()

    ColumnLayout {
        id: layout

        anchors.fill: parent
        spacing: Tokens.spacing.medium

        // ---------- Current conditions: city | temperature | stats ----------
        StyledRect {
            Layout.fillWidth: true
            implicitWidth: current.implicitWidth + Tokens.padding.large * 2
            implicitHeight: current.implicitHeight + Tokens.padding.large * 2
            radius: Tokens.rounding.large
            color: Colours.tPalette.m3surfaceContainer

            RowLayout {
                id: current

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.large

                ColumnLayout {
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: 150
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        text: Weather.city || Tr.tr("Loading...")
                        elide: Text.ElideRight
                        font: Tokens.font.title.builders.medium.weight(Font.DemiBold).build()
                        color: Colours.palette.m3onSurface
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: Tr.formatDateTime(new Date(), "dddd, MMMM d")
                        wrapMode: Text.WordWrap
                        font: Tokens.font.body.small
                        color: Colours.palette.m3onSurfaceVariant
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignCenter
                    spacing: Tokens.spacing.medium

                    Item {
                        Layout.fillWidth: true
                    }

                    MaterialIcon {
                        text: Weather.icon
                        fontStyle: Tokens.font.icon.builders.extraLarge.scale(1.6).build()
                        color: Colours.palette.m3secondary
                        animate: true
                    }

                    ColumnLayout {
                        spacing: -Tokens.spacing.small

                        StyledText {
                            text: Weather.temp
                            font: Tokens.font.body.builders.large.size(38).weight(Font.Medium).build()
                            color: Colours.palette.m3primary
                        }

                        StyledText {
                            Layout.leftMargin: Tokens.padding.extraSmall
                            text: Weather.description
                            font: Tokens.font.body.small
                            color: Colours.palette.m3onSurfaceVariant
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }
                }

                GridLayout {
                    Layout.preferredWidth: 320
                    columns: 2
                    rowSpacing: Tokens.spacing.small
                    columnSpacing: Tokens.spacing.small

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
                        value: `${Weather.sunrise} – ${Weather.sunset}`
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
                    implicitWidth: 92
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

    component Stat: StyledRect {
        id: stat

        property string icon
        property string label
        property string value
        property color colour

        Layout.fillWidth: true
        implicitHeight: statRow.implicitHeight + Tokens.padding.small * 2
        radius: Tokens.rounding.medium
        color: Colours.tPalette.m3surfaceContainerHigh

        RowLayout {
            id: statRow

            anchors.fill: parent
            anchors.leftMargin: Tokens.padding.medium
            anchors.rightMargin: Tokens.padding.small
            spacing: Tokens.spacing.small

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
