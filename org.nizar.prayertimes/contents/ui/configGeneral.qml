import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    id: page

    property alias cfg_cityName: cityNameField.text
    property alias cfg_latitude: latitudeSpin.value
    property alias cfg_longitude: longitudeSpin.value
    property alias cfg_timezoneOffset: timezoneSpin.value
    property alias cfg_autoTimeFormat: autoTimeFormatCheck.checked
    property alias cfg_use24Hour: use24HourCheck.checked
    property alias cfg_calcMethod: calcMethodCombo.currentValue
    property alias cfg_asrMethod: asrMethodCombo.currentValue
    property alias cfg_fajrOffset: fajrOffsetSpin.value
    property alias cfg_dhuhrOffset: dhuhrOffsetSpin.value
    property alias cfg_asrOffset: asrOffsetSpin.value
    property alias cfg_maghribOffset: maghribOffsetSpin.value
    property alias cfg_ishaOffset: ishaOffsetSpin.value
    property alias cfg_alertsEnabled: alertsEnabledCheck.checked
    property alias cfg_preAlertMinutes: preAlertMinutesSpin.value
    property alias cfg_alertAtPrayerTime: alertAtPrayerTimeCheck.checked
    property alias cfg_bypassDnd: bypassDndCheck.checked
    property alias cfg_duaPopupDurationSec: duaPopupDurationSpin.value
    property alias cfg_autoDuaEnabled: autoDuaCheck.checked
    property alias cfg_duaIntervalMinutes: duaIntervalSpin.value

    Kirigami.FormLayout {
        Layout.fillWidth: true

        QQC2.Label {
            Layout.fillWidth: true
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            text: i18n("Location & Coordinates")
            font.bold: true
            color: Kirigami.Theme.highlightedTextColor
        }

        QQC2.TextField {
            id: cityNameField
            Kirigami.FormData.label: i18n("City name:")
            Layout.fillWidth: true
            placeholderText: i18n("Nanchang")
        }

        QQC2.DoubleSpinBox {
            id: latitudeSpin
            Kirigami.FormData.label: i18n("Latitude:")
            Layout.fillWidth: true
            from: -90.0
            to: 90.0
            stepSize: 0.0001
            decimals: 4
            value: 28.6829
        }

        QQC2.DoubleSpinBox {
            id: longitudeSpin
            Kirigami.FormData.label: i18n("Longitude:")
            Layout.fillWidth: true
            from: -180.0
            to: 180.0
            stepSize: 0.0001
            decimals: 4
            value: 115.8579
        }

        QQC2.DoubleSpinBox {
            id: timezoneSpin
            Kirigami.FormData.label: i18n("UTC offset:")
            Layout.fillWidth: true
            from: -12.0
            to: 14.0
            stepSize: 0.5
            decimals: 1
            value: 8.0
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.smallSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            text: i18n("Time Format")
            font.bold: true
            color: Kirigami.Theme.highlightedTextColor
        }

        QQC2.CheckBox {
            id: autoTimeFormatCheck
            Kirigami.FormData.label: i18n("System format:")
            text: i18n("Follow the system locale automatically")
        }

        QQC2.CheckBox {
            id: use24HourCheck
            Kirigami.FormData.label: i18n("Clock format:")
            text: i18n("Use 24-hour time")
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.smallSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            text: i18n("Calculation Rules")
            font.bold: true
            color: Kirigami.Theme.highlightedTextColor
        }

        QQC2.ComboBox {
            id: calcMethodCombo
            Kirigami.FormData.label: i18n("Method:")
            Layout.fillWidth: true
            implicitWidth: 300
            model: [
                {
                    label: i18n("Muslim World League (MWL)"),
                    value: "MWL"
                },
                {
                    label: i18n("Umm al-Qura"),
                    value: "UmmAlQura"
                },
                {
                    label: i18n("Islamic Society of North America (ISNA)"),
                    value: "ISNA"
                },
                {
                    label: i18n("Egyptian General Authority of Survey"),
                    value: "Egyptian"
                },
                {
                    label: i18n("University of Islamic Sciences, Karachi"),
                    value: "Karachi"
                }
            ]
            textRole: "label"
            valueRole: "value"
        }

        QQC2.ComboBox {
            id: asrMethodCombo
            Kirigami.FormData.label: i18n("Asr method:")
            Layout.fillWidth: true
            implicitWidth: 300
            model: [
                {
                    label: i18n("Standard / Shafi'i"),
                    value: "Standard"
                },
                {
                    label: i18n("Hanafi"),
                    value: "Hanafi"
                }
            ]
            textRole: "label"
            valueRole: "value"
        }

        QQC2.SpinBox {
            id: fajrOffsetSpin
            Kirigami.FormData.label: i18n("Fajr offset:")
            Layout.fillWidth: true
            from: -30
            to: 30
            stepSize: 1
            value: 0
        }

        QQC2.SpinBox {
            id: dhuhrOffsetSpin
            Kirigami.FormData.label: i18n("Dhuhr offset:")
            Layout.fillWidth: true
            from: -30
            to: 30
            stepSize: 1
            value: 0
        }

        QQC2.SpinBox {
            id: asrOffsetSpin
            Kirigami.FormData.label: i18n("Asr offset:")
            Layout.fillWidth: true
            from: -30
            to: 30
            stepSize: 1
            value: 0
        }

        QQC2.SpinBox {
            id: maghribOffsetSpin
            Kirigami.FormData.label: i18n("Maghrib offset:")
            Layout.fillWidth: true
            from: -30
            to: 30
            stepSize: 1
            value: 0
        }

        QQC2.SpinBox {
            id: ishaOffsetSpin
            Kirigami.FormData.label: i18n("Isha offset:")
            Layout.fillWidth: true
            from: -30
            to: 30
            stepSize: 1
            value: 0
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.smallSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            text: i18n("Notifications & Alerts")
            font.bold: true
            color: Kirigami.Theme.highlightedTextColor
        }

        QQC2.CheckBox {
            id: alertsEnabledCheck
            Kirigami.FormData.label: i18n("Prayer alerts:")
            text: i18n("Enable prayer notifications")
        }

        QQC2.SpinBox {
            id: preAlertMinutesSpin
            Kirigami.FormData.label: i18n("Advance alert:")
            Layout.fillWidth: true
            from: 0
            to: 30
            stepSize: 5
            value: 5
        }

        QQC2.CheckBox {
            id: alertAtPrayerTimeCheck
            Kirigami.FormData.label: i18n("Prayer-time alert:")
            text: i18n("Notify when a prayer begins")
        }

        QQC2.CheckBox {
            id: bypassDndCheck
            Kirigami.FormData.label: i18n("Do Not Disturb:")
            text: i18n("Notify even in Do Not Disturb / Silent Mode")
        }

        QQC2.CheckBox {
            id: autoDuaCheck
            Kirigami.FormData.label: i18n("Automatic duas:")
            text: i18n("Show a random dua automatically")
        }

        QQC2.SpinBox {
            id: duaIntervalSpin
            Kirigami.FormData.label: i18n("Dua interval (minutes):")
            Layout.fillWidth: true
            from: 1
            to: 1440
            stepSize: 1
            editable: true
            enabled: autoDuaCheck.checked
            value: 60
        }

        QQC2.SpinBox {
            id: duaPopupDurationSpin
            Kirigami.FormData.label: i18n("Dua Popup Duration (seconds):")
            Layout.fillWidth: true
            from: 2
            to: 30
            stepSize: 1
            value: 5
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.leftMargin: Kirigami.Units.largeSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            wrapMode: Text.WordWrap
            text: i18n("Automatic duas use an in-memory cache and Arabic-only notification bodies.")
            color: Kirigami.Theme.textColor
            opacity: 0.75
            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
        }

        QQC2.Label {
            Layout.fillWidth: true
            Layout.leftMargin: Kirigami.Units.largeSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            wrapMode: Text.WordWrap
            text: i18n("Sends prayer alerts with critical urgency so they appear over DND and fullscreen apps.")
            color: Kirigami.Theme.textColor
            opacity: 0.75
            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
        }
    }
}
