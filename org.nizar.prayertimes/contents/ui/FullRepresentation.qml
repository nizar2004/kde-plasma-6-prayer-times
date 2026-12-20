pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

Item {
    id: root

    required property PlasmoidItem plasmoidItem

    readonly property color primaryTextColor: "#FFFFFF"
    readonly property color mutedTextColor: "#8B949E"
    readonly property color goldColor: "#D4AF37"
    readonly property color heroTextColor: "#E2B13C"
    readonly property color dividerColor: "#21262D"
    readonly property color rowDividerColor: "#1E2228"
    readonly property color heroBackgroundColor: "#161B22"
    readonly property color heroBorderColor: "#C59B27"
    readonly property color activePillColor: Qt.alpha("#C59B27", 0.18)
    readonly property color buttonBackgroundColor: "#171B22"
    readonly property color buttonBorderColor: "#3A424D"
    readonly property color buttonHoverBorderColor: "#4B5563"

    // Fixed width of the left status/icon column so every row (and the active
    // highlight pill) starts and ends at exactly the same offsets.
    readonly property int statusColumnWidth: 38
    readonly property string alertsIconName: plasmoidItem.alertsEnabled ? "bell.svg" : "bell-off.svg"

    // Resolves an icon from contents/icons relative to this QML file.
    function iconUrl(fileName) {
        return Qt.resolvedUrl("../icons/" + fileName);
    }

    // Transparent and flat: Plasma's native Breeze Dark System Tray surface is
    // the only popup background. No secondary outer card or frame is drawn.
    implicitWidth: 360
    width: 360
    implicitHeight: content.implicitHeight + 26
    height: implicitHeight
    Layout.minimumWidth: 360
    Layout.preferredWidth: 360
    Layout.minimumHeight: implicitHeight
    Layout.preferredHeight: implicitHeight

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.topMargin: 14
        height: implicitHeight
        spacing: 0

        // Header: gold mosque/crescent icon, title and subtitle
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            spacing: 10

            Image {
                Layout.preferredWidth: 38
                Layout.preferredHeight: 38
                source: Qt.resolvedUrl("../icons/logo.svg")
                sourceSize.width: 38
                sourceSize.height: 38
                fillMode: Image.PreserveAspectFit
                smooth: true
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    text: i18n("Prayer Times")
                    color: root.primaryTextColor
                    font.pixelSize: 18
                    font.bold: true
                }

                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    text: i18n("%1 • %2", plasmoidItem.cityName, plasmoidItem.dateLabel)
                    color: root.mutedTextColor
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }
            }
        }

        // Full-width divider under the header
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: root.dividerColor
        }

        // Next prayer hero card
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 60
            Layout.topMargin: 9
            Layout.bottomMargin: 8
            radius: 8
            color: root.heroBackgroundColor
            border.width: 1
            border.color: root.heroBorderColor

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: 7
                anchors.bottomMargin: 7
                spacing: 8

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3

                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        text: plasmoidItem.nextPrayerHeroText.toUpperCase()
                        color: root.heroTextColor
                        font.pixelSize: 14
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 5

                        Kirigami.Icon {
                            Layout.preferredWidth: 13
                            Layout.preferredHeight: 13
                            source: root.iconUrl("clock.svg")
                            color: root.mutedTextColor
                            isMask: true
                        }

                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: plasmoidItem.nextPrayerHeroDetail
                            color: root.mutedTextColor
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    spacing: 0

                    Text {
                        Layout.alignment: Qt.AlignRight
                        text: plasmoidItem.nextPrayerArabic
                        color: root.goldColor
                        font.pixelSize: 15
                        font.bold: true
                    }

                    PlasmaComponents.Label {
                        Layout.alignment: Qt.AlignRight
                        text: plasmoidItem.nextPrayerDisplayTime
                        color: root.heroTextColor
                        font.pixelSize: 14
                        font.bold: true
                    }
                }
            }
        }

        // Prayer schedule rows
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Repeater {
                id: prayerRepeater
                model: plasmoidItem.prayerRows

                delegate: Item {
                    id: prayerRow

                    required property int index
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredHeight: 29

                    // Full-width warm gold pill for the active/next prayer
                    Rectangle {
                        anchors.fill: parent
                        radius: 7
                        color: root.activePillColor
                        visible: prayerRow.modelData.isActive
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 10
                        spacing: 0

                        // Fixed-width status column: checkmark, prayer icon or active dot
                        Item {
                            id: statusColumn

                            implicitWidth: root.statusColumnWidth
                            Layout.preferredWidth: root.statusColumnWidth
                            Layout.minimumWidth: root.statusColumnWidth
                            Layout.preferredHeight: 29

                            // Checkmark for prayers that are truly over
                            Kirigami.Icon {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                width: 13
                                height: 13
                                source: root.iconUrl("check.svg")
                                color: root.mutedTextColor
                                isMask: true
                                visible: prayerRow.modelData.isPassed
                            }

                            // Prayer-specific icon (dawn, sunrise, sun, clock, sunset, moon)
                            Kirigami.Icon {
                                anchors.left: parent.left
                                anchors.leftMargin: 18
                                anchors.verticalCenter: parent.verticalCenter
                                width: 15
                                height: 15
                                source: root.iconUrl(prayerRow.modelData.icon)
                                color: root.mutedTextColor
                                isMask: true
                                visible: !prayerRow.modelData.isActive
                            }

                            // Active prayer: soft glow + solid gold dot
                            Rectangle {
                                anchors.left: parent.left
                                anchors.leftMargin: 18
                                anchors.verticalCenter: parent.verticalCenter
                                width: 15
                                height: 15
                                radius: 7.5
                                color: Qt.alpha(root.goldColor, 0.22)
                                visible: prayerRow.modelData.isActive
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.leftMargin: 22
                                anchors.verticalCenter: parent.verticalCenter
                                width: 7
                                height: 7
                                radius: 3.5
                                color: root.heroTextColor
                                visible: prayerRow.modelData.isActive
                            }
                        }

                        // English prayer name (+ "Tomorrow" marker on rollover)
                        RowLayout {
                            Layout.preferredWidth: 92
                            Layout.minimumWidth: 70
                            spacing: 5

                            PlasmaComponents.Label {
                                Layout.fillWidth: true
                                text: prayerRow.modelData.name
                                color: prayerRow.modelData.isActive ? root.primaryTextColor : root.mutedTextColor
                                font.pixelSize: 13
                                font.bold: prayerRow.modelData.isActive
                                elide: Text.ElideRight
                            }

                            PlasmaComponents.Label {
                                Layout.preferredWidth: prayerRow.modelData.isTomorrow ? 44 : 0
                                text: i18n("Tomorrow")
                                color: root.mutedTextColor
                                font.pixelSize: 10
                                visible: prayerRow.modelData.isTomorrow
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 6
                        }

                        // Arabic prayer name
                        Text {
                            Layout.preferredWidth: 54
                            Layout.minimumWidth: 44
                            text: prayerRow.modelData.arabic
                            color: prayerRow.modelData.isActive ? root.goldColor : root.mutedTextColor
                            font.pixelSize: 13
                            horizontalAlignment: Text.AlignRight
                            elide: Text.ElideRight
                        }

                        // Prayer time, right aligned with breathing room
                        PlasmaComponents.Label {
                            Layout.preferredWidth: 72
                            Layout.minimumWidth: 62
                            text: prayerRow.modelData.time
                            color: prayerRow.modelData.isActive ? root.heroTextColor : root.mutedTextColor
                            font.pixelSize: 13
                            font.bold: prayerRow.modelData.isActive
                            horizontalAlignment: Text.AlignRight
                        }
                    }

                    // Subtle divider between rows
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1
                        color: root.rowDividerColor
                        visible: index < prayerRepeater.count - 1
                    }
                }
            }
        }

        // Divider above the footer
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            Layout.topMargin: 2
            color: root.dividerColor
        }

        // Footer: calculation summary and alerts toggle
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 8
            spacing: 10

            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: plasmoidItem.calculationSummary
                color: root.mutedTextColor
                font.pixelSize: 11
                elide: Text.ElideRight
            }

            QQC2.Button {
                id: duaButton

                Layout.preferredWidth: 118
                Layout.minimumWidth: 118
                Layout.preferredHeight: 26
                padding: 5
                hoverEnabled: true
                text: i18n("Random Dua")
                onClicked: plasmoidItem.showRandomDua()

                contentItem: PlasmaComponents.Label {
                    text: duaButton.text
                    color: root.primaryTextColor
                    font.pixelSize: 11
                    horizontalAlignment: Text.AlignHCenter
                }

                background: Rectangle {
                    radius: 7
                    color: root.buttonBackgroundColor
                    border.width: 1
                    border.color: duaButton.hovered ? root.buttonHoverBorderColor : root.buttonBorderColor
                }

                PlasmaComponents.ToolTip {
                    text: i18n("Show a random Arabic dua")
                }
            }

            QQC2.Button {
                id: alertsButton

                Layout.preferredWidth: 106
                Layout.minimumWidth: 106
                Layout.preferredHeight: 26
                padding: 5
                hoverEnabled: true
                text: plasmoidItem.alertsEnabled ? i18n("Alerts Enabled") : i18n("Alerts Muted")
                onClicked: plasmoidItem.toggleAlerts()

                contentItem: RowLayout {
                    spacing: 5

                    Kirigami.Icon {
                        Layout.preferredWidth: 13
                        Layout.preferredHeight: 13
                        source: root.iconUrl(root.alertsIconName)
                        color: root.primaryTextColor
                        isMask: true
                    }

                    PlasmaComponents.Label {
                        text: alertsButton.text
                        color: root.primaryTextColor
                        font.pixelSize: 11
                    }
                }

                background: Rectangle {
                    radius: 7
                    color: root.buttonBackgroundColor
                    border.width: 1
                    border.color: alertsButton.hovered ? root.buttonHoverBorderColor : root.buttonBorderColor
                }

                PlasmaComponents.ToolTip {
                    text: plasmoidItem.alertsEnabled ? i18n("Disable prayer notifications") : i18n("Enable prayer notifications")
                }
            }
        }
    }
}
