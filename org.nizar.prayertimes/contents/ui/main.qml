pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support
import "prayerCalc.js" as PrayerCalc

PlasmoidItem {
    id: root

    // Package relative icon (contents/icons/logo.svg). Plasma resolves the
    // leading "/" against the package's contents directory, so the same logo
    // is used by the widget picker, the About page and the applet itself.
    Plasmoid.icon: "/icons/logo.svg"
    Plasmoid.title: i18n("Prayer Times")

    property var prayerData: ({
            dateLabel: "",
            times: {
                fajr: "--",
                sunrise: "--",
                dhuhr: "--",
                asr: "--",
                maghrib: "--",
                isha: "--"
            },
            minutes: {
                fajr: null,
                sunrise: null,
                dhuhr: null,
                asr: null,
                maghrib: null,
                isha: null
            },
            qibla: {
                bearing: 0.0,
                direction: "--"
            },
            methodLabel: "MWL",
            asrMethodLabel: "Standard"
        })
    property var tomorrowData: prayerData
    property string calculatedDateKey: ""
    property string nextPrayerKey: ""
    property string nextPrayerName: "—"
    property string nextPrayerArabic: "—"
    property string nextPrayerDisplayTime: "--"
    property int nextPrayerMinute: -1
    property int currentMinutes: 0
    property int countdownMinutes: 0
    property bool nextPrayerIsTomorrow: false
    property string lastNotifiedKey: ""
    // Row models consumed by FullRepresentation. Rebuilt on every recalculation
    // so rollover (tomorrow's Fajr) is reflected without stale "passed" flags.
    property var prayerRows: []

    readonly property string cityName: plasmoid.configuration.cityName || "Nanchang"
    readonly property bool alertsEnabled: Boolean(plasmoid.configuration.alertsEnabled)
    readonly property var duaCategories: ["dhikr", "protection", "gratitude", "guidance", "knowledge", "parents", "forgiveness", "distress"]
    property var duaCache: ({})
    property bool duaRequestActive: false
    readonly property int duaPopupDurationSec: Math.min(30, Math.max(2, Number(plasmoid.configuration.duaPopupDurationSec) || 5))
    readonly property int duaPopupDurationMs: root.duaPopupDurationSec * 1000
    readonly property bool autoDuaEnabled: Boolean(plasmoid.configuration.autoDuaEnabled)
    readonly property int duaIntervalMinutes: Math.min(1440, Math.max(1, Number(plasmoid.configuration.duaIntervalMinutes) || 60))
    readonly property int duaIntervalMs: root.duaIntervalMinutes * 60 * 1000
    readonly property string dateLabel: prayerData.dateLabel || ""
    readonly property bool localeUses24Hour: {
        const pattern = Qt.locale().timeFormat();
        return pattern.indexOf("H") >= 0 || pattern.indexOf("k") >= 0;
    }
    readonly property bool effectiveUse24Hour: plasmoid.configuration.autoTimeFormat ? localeUses24Hour : plasmoid.configuration.use24Hour

    // Human readable countdown.
    //
    // More than 60 minutes is rendered as hours and minutes (458 -> "7h 38m"),
    // 60 minutes and below stays in plain minutes. The numeric
    // countdownMinutes property is deliberately left untouched so that the
    // notification checks keep comparing against the raw minute count.
    readonly property string countdownDurationCompact: {
        if (countdownMinutes <= 0) {
            return "";
        }
        if (countdownMinutes > 60) {
            return i18n("%1h %2m", Math.floor(countdownMinutes / 60), countdownMinutes % 60);
        }
        return i18n("%1m", countdownMinutes);
    }
    readonly property string countdownDurationLabel: {
        if (countdownMinutes <= 0) {
            return "";
        }
        if (countdownMinutes > 60) {
            const hours = Math.floor(countdownMinutes / 60);
            const minutes = countdownMinutes % 60;
            return minutes === 0 ? i18n("%1h left", hours) : i18n("%1h %2m left", hours, minutes);
        }
        return i18n("%1 min left", countdownMinutes);
    }

    readonly property string nextPrayerHeroText: {
        if (nextPrayerKey === "") {
            return i18n("Next prayer");
        }
        if (countdownMinutes === 0) {
            return i18n("Next: %1 now", nextPrayerName);
        }
        // The detail line already carries the "Tomorrow" marker, so the
        // headline stays short enough to avoid being elided.
        return i18n("Next: %1 in %2", nextPrayerName, root.countdownDurationCompact);
    }
    readonly property string nextPrayerHeroDetail: {
        if (countdownMinutes === 0) {
            return root.nextPrayerDisplayTime;
        }
        return root.nextPrayerIsTomorrow ? i18n("Tomorrow • %1 • %2", root.nextPrayerDisplayTime, root.countdownDurationLabel) : i18n("%1 • %2", root.nextPrayerDisplayTime, root.countdownDurationLabel);
    }
    readonly property string nextPrayerTooltip: {
        if (countdownMinutes === 0) {
            return i18n("Next: %1 at %2", root.nextPrayerName, root.nextPrayerDisplayTime);
        }
        return i18n("Next: %1 at %2 (%3)", root.nextPrayerName, root.nextPrayerDisplayTime, root.countdownDurationLabel);
    }
    readonly property string calculationSummary: {
        const parameterSummaries = {
            "MWL": "18°/17°",
            "UmmAlQura": "18.5°/90 min",
            "ISNA": "15°/15°",
            "Egyptian": "19.5°/17.5°",
            "Karachi": "18°/18°"
        };
        const method = root.prayerData.method || "MWL";
        const methodLabel = root.prayerData.methodLabel || "MWL";
        return i18n("Calculation: %1 (%2)", methodLabel, parameterSummaries[method] || parameterSummaries["MWL"]);
    }

    toolTipMainText: root.nextPrayerTooltip

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Show Random Dua")
            icon.name: "format-text-blockquote-symbolic"
            shortcut: "Ctrl+Alt+D"
            onTriggered: root.showRandomDua()
        }
    ]

    compactRepresentation: CompactRepresentation {
        plasmoidItem: root
        tooltipText: root.nextPrayerTooltip
    }

    fullRepresentation: FullRepresentation {
        plasmoidItem: root
    }

    function calculationOptions(date) {
        return {
            latitude: plasmoid.configuration.latitude,
            longitude: plasmoid.configuration.longitude,
            timezoneOffset: plasmoid.configuration.timezoneOffset,
            method: plasmoid.configuration.calcMethod,
            asrMethod: plasmoid.configuration.asrMethod,
            use24Hour: root.effectiveUse24Hour,
            date: date,
            adjustments: {
                fajr: plasmoid.configuration.fajrOffset,
                dhuhr: plasmoid.configuration.dhuhrOffset,
                asr: plasmoid.configuration.asrOffset,
                maghrib: plasmoid.configuration.maghribOffset,
                isha: plasmoid.configuration.ishaOffset
            }
        };
    }

    function toggleAlerts() {
        plasmoid.configuration.alertsEnabled = !root.alertsEnabled;
        if (plasmoid.configuration.writeConfig) {
            plasmoid.configuration.writeConfig();
        }
    }

    function prayerName(key) {
        switch (key) {
        case "fajr":
            return i18n("Fajr");
        case "dhuhr":
            return i18n("Dhuhr");
        case "asr":
            return i18n("Asr");
        case "maghrib":
            return i18n("Maghrib");
        case "isha":
            return i18n("Isha");
        default:
            return i18n("Prayer");
        }
    }

    function prayerArabicName(key) {
        switch (key) {
        case "fajr":
            return "الفجر";
        case "dhuhr":
            return "الظهر";
        case "asr":
            return "العصر";
        case "maghrib":
            return "المغرب";
        case "isha":
            return "العشاء";
        default:
            return "الصلاة";
        }
    }

    function formatDateKey(date) {
        const y = date.getUTCFullYear();
        const m = String(date.getUTCMonth() + 1).padStart(2, "0");
        const d = String(date.getUTCDate()).padStart(2, "0");
        return `${y}-${m}-${d}`;
    }

    // Builds the six schedule rows shown in the popup.
    //
    // Rollover handling: when every prayer of today has already passed, the
    // next prayer is tomorrow's Fajr. In that case the Fajr row is rendered
    // from tomorrow's data (tomorrow's time, not marked as passed) while the
    // remaining rows keep today's times and stay marked as passed.
    function buildPrayerRows() {
        const definitions = [
            {
                key: "fajr",
                name: i18n("Fajr"),
                arabic: "الفجر",
                icon: "dawn.svg"
            },
            {
                key: "sunrise",
                name: i18n("Sunrise"),
                arabic: "الشروق",
                icon: "sunrise.svg"
            },
            {
                key: "dhuhr",
                name: i18n("Dhuhr"),
                arabic: "الظهر",
                icon: "sun.svg"
            },
            {
                key: "asr",
                name: i18n("Asr"),
                arabic: "العصر",
                icon: "clock.svg"
            },
            {
                key: "maghrib",
                name: i18n("Maghrib"),
                arabic: "المغرب",
                icon: "sunset.svg"
            },
            {
                key: "isha",
                name: i18n("Isha"),
                arabic: "العشاء",
                icon: "moon.svg"
            }
        ];

        const rows = [];
        for (let i = 0; i < definitions.length; i++) {
            const definition = definitions[i];
            const isActive = definition.key === root.nextPrayerKey;
            const rollToTomorrow = isActive && root.nextPrayerIsTomorrow;
            const sourceData = rollToTomorrow ? root.tomorrowData : root.prayerData;

            const minute = sourceData && sourceData.minutes ? sourceData.minutes[definition.key] : null;
            const time = sourceData && sourceData.times ? (sourceData.times[definition.key] || "--") : "--";
            const hasMinute = typeof minute === "number" && Number.isFinite(minute);
            const comparableMinute = rollToTomorrow ? 1440 + (hasMinute ? minute : 0) : minute;

            rows.push({
                key: definition.key,
                name: definition.name,
                arabic: definition.arabic,
                icon: definition.icon,
                time: time,
                minute: minute,
                isActive: isActive,
                isPassed: hasMinute && !isActive && root.currentMinutes > comparableMinute,
                isTomorrow: rollToTomorrow
            });
        }
        return rows;
    }

    function getCurrentMinutesForTimezone(now, offsetHours) {
        const target = new Date(now.getTime() + Number(offsetHours) * 3600000);
        return target.getUTCHours() * 60 + target.getUTCMinutes();
    }

    // Represents the configured timezone as a shifted UTC date. Reading the
    // shifted date with UTC accessors keeps the calculation independent of
    // the host machine's own timezone.
    function getTargetDate(now, offsetHours) {
        return new Date(now.getTime() + Number(offsetHours) * 3600000);
    }

    // Converts a target wall-clock date into the instant expected by
    // prayerCalc.js, which applies the timezone offset while extracting the
    // calendar date. Using noon avoids edge cases around midnight.
    function getCalculationDate(targetDate, offsetHours) {
        const year = targetDate.getUTCFullYear();
        const month = targetDate.getUTCMonth();
        const day = targetDate.getUTCDate();
        return new Date(Date.UTC(year, month, day, 12) - Number(offsetHours) * 3600000);
    }

    function shellEscape(str) {
        return `'${String(str).replace(/'/g, "'\\''")}'`;
    }

    function sendDesktopNotification(title, body, critical, timeoutMs = 0) {
        const urgency = critical ? "critical" : "normal";
        const timeout = Number(timeoutMs) > 0 ? ` -t ${Number(timeoutMs)}` : "";
        const cmd = `notify-send -u ${shellEscape(urgency)} -a ${shellEscape(i18n("Prayer Times"))}${timeout} ${shellEscape(title)} ${shellEscape(body)}`;
        notifySource.connectSource(cmd);
    }

    function displayRandomDua(category) {
        const duas = root.duaCache[category];
        if (!Array.isArray(duas) || duas.length === 0) {
            return;
        }

        const dua = duas[Math.floor(Math.random() * duas.length)];
        if (!dua || typeof dua.arabic !== "string" || dua.arabic.trim() === "") {
            return;
        }

        // The notification body intentionally contains only the Arabic text.
        sendDesktopNotification(i18n("Random Dua"), dua.arabic, false, root.duaPopupDurationMs);
    }

    function showRandomDua() {
        if (root.duaRequestActive) {
            return;
        }

        const category = root.duaCategories[Math.floor(Math.random() * root.duaCategories.length)];
        if (Array.isArray(root.duaCache[category]) && root.duaCache[category].length > 0) {
            displayRandomDua(category);
            return;
        }

        root.duaRequestActive = true;
        const request = new XMLHttpRequest();
        request.open("GET", `https://ummahapi.com/api/duas/category/${category}`, true);
        request.setRequestHeader("Accept", "application/json");
        request.onreadystatechange = function () {
            if (request.readyState !== 4) {
                return;
            }

            root.duaRequestActive = false;

            if (request.status !== 200) {
                sendDesktopNotification(i18n("Random Dua"), i18n("Could not fetch a dua."), false, root.duaPopupDurationMs);
                return;
            }

            let payload = null;
            try {
                payload = JSON.parse(request.responseText);
            } catch (error) {
                sendDesktopNotification(i18n("Random Dua"), i18n("Could not fetch a dua."), false, root.duaPopupDurationMs);
                return;
            }

            const duas = payload && payload.data && payload.data.duas;
            if (!Array.isArray(duas) || duas.length === 0) {
                sendDesktopNotification(i18n("Random Dua"), i18n("Could not fetch a dua."), false, root.duaPopupDurationMs);
                return;
            }

            root.duaCache[category] = duas;
            displayRandomDua(category);
        };
        request.send();
    }

    function checkNotifications() {
        if (!root.alertsEnabled || root.nextPrayerKey === "") {
            return;
        }

        const preAlertMins = Math.max(0, Number(plasmoid.configuration.preAlertMinutes) || 0);
        const alertAtStart = Boolean(plasmoid.configuration.alertAtPrayerTime);
        const bypassDnd = Boolean(plasmoid.configuration.bypassDnd);
        const dayTag = root.nextPrayerIsTomorrow ? `${root.calculatedDateKey}:tomorrow` : root.calculatedDateKey;

        if (preAlertMins > 0 && root.countdownMinutes === preAlertMins) {
            const eventKey = `${dayTag}:${root.nextPrayerKey}:pre:${preAlertMins}`;
            if (root.lastNotifiedKey !== eventKey) {
                root.lastNotifiedKey = eventKey;
                sendDesktopNotification(i18n("%1 in %2 minutes", root.nextPrayerName, preAlertMins), i18n("%1 begins at %2 (%3)", root.nextPrayerName, root.nextPrayerDisplayTime, root.cityName), bypassDnd);
            }
        }

        if (alertAtStart && root.countdownMinutes === 0) {
            const eventKey = `${dayTag}:${root.nextPrayerKey}:start`;
            if (root.lastNotifiedKey !== eventKey) {
                root.lastNotifiedKey = eventKey;
                sendDesktopNotification(i18n("%1 time", root.nextPrayerName), i18n("It is now time for %1 (%2)", root.nextPrayerName, root.cityName), bypassDnd);
            }
        }
    }

    function recalculatePrayerTimes(forceDateRefresh) {
        const now = new Date();
        const offset = Number(plasmoid.configuration.timezoneOffset);
        const safeOffset = Number.isFinite(offset) ? offset : 8.0;
        const targetNow = getTargetDate(now, safeOffset);
        const todayKey = formatDateKey(targetNow);

        if (forceDateRefresh || root.calculatedDateKey !== todayKey) {
            if (root.calculatedDateKey !== "" && root.calculatedDateKey !== todayKey) {
                root.lastNotifiedKey = "";
            }
            const tomorrow = new Date(targetNow.getTime());
            tomorrow.setUTCDate(tomorrow.getUTCDate() + 1);
            root.prayerData = PrayerCalc.calculatePrayerTimes(calculationOptions(getCalculationDate(targetNow, safeOffset)));
            root.tomorrowData = PrayerCalc.calculatePrayerTimes(calculationOptions(getCalculationDate(tomorrow, safeOffset)));
            root.calculatedDateKey = todayKey;
        }

        const minsNow = targetNow.getUTCHours() * 60 + targetNow.getUTCMinutes();
        root.currentMinutes = minsNow;

        const order = ["fajr", "dhuhr", "asr", "maghrib", "isha"];
        let foundKey = "";
        let foundMinute = -1;
        let foundDisplay = "--";
        let isTomorrow = false;

        for (let i = 0; i < order.length; i++) {
            const k = order[i];
            const m = root.prayerData.minutes ? root.prayerData.minutes[k] : null;
            if (typeof m === "number" && Number.isFinite(m) && m >= minsNow) {
                foundKey = k;
                foundMinute = m;
                foundDisplay = (root.prayerData.times && root.prayerData.times[k]) || "--";
                break;
            }
        }

        if (foundKey === "") {
            const fajrTomorrowMin = root.tomorrowData && root.tomorrowData.minutes ? root.tomorrowData.minutes.fajr : null;
            if (typeof fajrTomorrowMin === "number" && Number.isFinite(fajrTomorrowMin)) {
                foundKey = "fajr";
                foundMinute = 1440 + fajrTomorrowMin;
                foundDisplay = (root.tomorrowData.times && root.tomorrowData.times.fajr) || "--";
                isTomorrow = true;
            }
        }

        root.nextPrayerKey = foundKey;
        root.nextPrayerName = foundKey ? prayerName(foundKey) : "—";
        root.nextPrayerArabic = foundKey ? prayerArabicName(foundKey) : "—";
        root.nextPrayerDisplayTime = foundDisplay;
        root.nextPrayerMinute = foundMinute;
        root.nextPrayerIsTomorrow = isTomorrow;
        root.countdownMinutes = foundMinute >= 0 ? Math.max(0, foundMinute - minsNow) : 0;

        root.prayerRows = root.buildPrayerRows();

        checkNotifications();
    }

    Plasma5Support.DataSource {
        id: notifySource
        engine: "executable"
        connectedSources: []
        onNewData: function (sourceName, data) {
            disconnectSource(sourceName);
        }
    }

    Timer {
        id: minuteTimer
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.recalculatePrayerTimes(false)
    }

    Timer {
        id: autoDuaTimer
        interval: plasmoid.configuration.duaIntervalMinutes * 60 * 1000
        repeat: true
        running: root.autoDuaEnabled
        triggeredOnStart: false
        onTriggered: root.showRandomDua()
    }

    Connections {
        target: plasmoid.configuration
        function onCityNameChanged() {
            root.recalculatePrayerTimes(true);
        }
        function onLatitudeChanged() {
            root.recalculatePrayerTimes(true);
        }
        function onLongitudeChanged() {
            root.recalculatePrayerTimes(true);
        }
        function onTimezoneOffsetChanged() {
            root.recalculatePrayerTimes(true);
        }
        function onAutoTimeFormatChanged() {
            root.recalculatePrayerTimes(true);
        }
        function onUse24HourChanged() {
            root.recalculatePrayerTimes(true);
        }
        function onCalcMethodChanged() {
            root.recalculatePrayerTimes(true);
        }
        function onAsrMethodChanged() {
            root.recalculatePrayerTimes(true);
        }
        function onFajrOffsetChanged() {
            root.recalculatePrayerTimes(true);
        }
        function onDhuhrOffsetChanged() {
            root.recalculatePrayerTimes(true);
        }
        function onAsrOffsetChanged() {
            root.recalculatePrayerTimes(true);
        }
        function onMaghribOffsetChanged() {
            root.recalculatePrayerTimes(true);
        }
        function onIshaOffsetChanged() {
            root.recalculatePrayerTimes(true);
        }
        function onAlertsEnabledChanged() {
            root.checkNotifications();
        }
        function onPreAlertMinutesChanged() {
            root.checkNotifications();
        }
        function onAlertAtPrayerTimeChanged() {
            root.checkNotifications();
        }
        function onBypassDndChanged() {
            root.checkNotifications();
        }
        function onAutoDuaEnabledChanged() {
            if (root.autoDuaEnabled) {
                autoDuaTimer.restart();
            }
        }
        function onDuaIntervalMinutesChanged() {
            if (root.autoDuaEnabled) {
                autoDuaTimer.restart();
            }
        }
    }

    Component.onCompleted: {
        recalculatePrayerTimes(true);
    }
}
