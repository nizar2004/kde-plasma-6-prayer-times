/*
 * Offline prayer-time and Qibla calculations for the Prayer Times plasmoid.
 * Astronomical values use the US Naval Observatory solar-position method.
 */
.pragma library

var CALCULATION_METHODS = {
    "MWL": {
        fajrAngle: 18.0,
        ishaAngle: 17.0
    },
    "UmmAlQura": {
        fajrAngle: 18.5,
        ishaInterval: 90
    },
    "ISNA": {
        fajrAngle: 15.0,
        ishaAngle: 15.0
    },
    "Egyptian": {
        fajrAngle: 19.5,
        ishaAngle: 17.5
    },
    "Karachi": {
        fajrAngle: 18.0,
        ishaAngle: 18.0
    }
};

var KAABA_LATITUDE = 21.4225;
var KAABA_LONGITUDE = 39.8262;
var SUNRISE_DEPRESSION = 0.833;

function radiansToDegrees(value) {
    return value * 180.0 / Math.PI;
}

function degreesToRadians(value) {
    return value * Math.PI / 180.0;
}

function fixAngle(angle) {
    var result = angle - 360.0 * Math.floor(angle / 360.0);
    return result < 0.0 ? result + 360.0 : result;
}

function fixHour(hour) {
    var result = hour - 24.0 * Math.floor(hour / 24.0);
    return result < 0.0 ? result + 24.0 : result;
}

function normalizeMinutes(minutes) {
    var result = minutes % 1440.0;
    return result < 0.0 ? result + 1440.0 : result;
}

function clamp(value, minimum, maximum) {
    return Math.max(minimum, Math.min(maximum, value));
}

function numberOr(value, fallback) {
    var parsed = Number(value);
    return isFinite(parsed) ? parsed : fallback;
}

function shiftedDate(date, timezoneOffset) {
    var source = date instanceof Date ? date : new Date();
    return new Date(source.getTime() + timezoneOffset * 3600000.0);
}

function datePartsForTimezone(date, timezoneOffset) {
    var shifted = shiftedDate(date, numberOr(timezoneOffset, 0.0));
    return {
        year: shifted.getUTCFullYear(),
        month: shifted.getUTCMonth(),
        day: shifted.getUTCDate()
    };
}

function dateKeyForTimezone(date, timezoneOffset) {
    var parts = datePartsForTimezone(date, timezoneOffset);
    var month = String(parts.month + 1);
    var day = String(parts.day);
    if (month.length < 2) {
        month = "0" + month;
    }
    if (day.length < 2) {
        day = "0" + day;
    }
    return parts.year + "-" + month + "-" + day;
}

function minutesForTimezone(date, timezoneOffset) {
    var shifted = shiftedDate(date, numberOr(timezoneOffset, 0.0));
    return shifted.getUTCHours() * 60 + shifted.getUTCMinutes();
}

function formatDate(date, timezoneOffset) {
    var parts = datePartsForTimezone(date, timezoneOffset);
    var dateAtMidnight = new Date(Date.UTC(parts.year, parts.month, parts.day));
    var weekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
    var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    return weekdays[dateAtMidnight.getUTCDay()] + " " + parts.day + " " + months[parts.month];
}

function sunPosition(julianDate) {
    var daysSinceJ2000 = julianDate - 2451545.0;
    var meanAnomaly = fixAngle(357.529 + 0.98560028 * daysSinceJ2000);
    var meanLongitude = fixAngle(280.459 + 0.98564736 * daysSinceJ2000);
    var eclipticLongitude = fixAngle(meanLongitude
        + 1.915 * Math.sin(degreesToRadians(meanAnomaly))
        + 0.020 * Math.sin(degreesToRadians(2.0 * meanAnomaly)));
    var obliquity = 23.439 - 0.00000036 * daysSinceJ2000;
    var rightAscensionHours = radiansToDegrees(Math.atan2(
        Math.cos(degreesToRadians(obliquity)) * Math.sin(degreesToRadians(eclipticLongitude)),
        Math.cos(degreesToRadians(eclipticLongitude)))) / 15.0;
    var equationOfTime = meanLongitude / 15.0 - fixHour(rightAscensionHours);
    var declination = radiansToDegrees(Math.asin(
        Math.sin(degreesToRadians(obliquity)) * Math.sin(degreesToRadians(eclipticLongitude))));

    return {
        declination: declination,
        equationOfTime: equationOfTime
    };
}

function hourAngleForAltitude(altitudeDegrees, latitude, declination) {
    var latitudeRadians = degreesToRadians(latitude);
    var declinationRadians = degreesToRadians(declination);
    var cosineHourAngle = (
        Math.sin(degreesToRadians(altitudeDegrees))
        - Math.sin(latitudeRadians) * Math.sin(declinationRadians)
    ) / (Math.cos(latitudeRadians) * Math.cos(declinationRadians));

    if (cosineHourAngle > 1.0 || cosineHourAngle < -1.0) {
        return null;
    }

    return radiansToDegrees(Math.acos(clamp(cosineHourAngle, -1.0, 1.0))) / 15.0;
}

function asrHourOffset(factor, latitude, declination) {
    var shadowAngle = Math.atan2(
        1.0,
        factor + Math.tan(degreesToRadians(Math.abs(latitude - declination)))
    );
    return hourAngleForAltitude(radiansToDegrees(shadowAngle), latitude, declination);
}

function offsetOrZero(adjustments, key) {
    if (!adjustments) {
        return 0;
    }
    return numberOr(adjustments[key], 0.0);
}

function roundedMinutes(rawMinutes, adjustmentMinutes) {
    if (rawMinutes === null || !isFinite(rawMinutes)) {
        return null;
    }
    return Math.round(normalizeMinutes(rawMinutes + adjustmentMinutes));
}

function formatTime(minutes, use24Hour) {
    if (minutes === null || !isFinite(minutes)) {
        return "--";
    }

    var normalized = Math.round(normalizeMinutes(minutes));
    var hour = Math.floor(normalized / 60.0) % 24;
    var minute = normalized % 60;
    var minuteText = minute < 10 ? "0" + minute : String(minute);

    if (use24Hour) {
        var hour24Text = hour < 10 ? "0" + hour : String(hour);
        return hour24Text + ":" + minuteText;
    }

    var suffix = hour < 12 ? "AM" : "PM";
    var hour12 = hour % 12;
    if (hour12 === 0) {
        hour12 = 12;
    }
    return hour12 + ":" + minuteText + " " + suffix;
}

function methodLabel(methodKey) {
    switch (methodKey) {
    case "UmmAlQura":
        return "Umm al-Qura";
    case "ISNA":
        return "ISNA";
    case "Egyptian":
        return "Egyptian";
    case "Karachi":
        return "Karachi";
    case "MWL":
        return "MWL";
    default:
        return "MWL";
    }
}

function asrMethodLabel(asrMethod) {
    return asrMethod === "Hanafi" ? "Hanafi" : "Standard";
}

function calculateQibla(latitude, longitude) {
    var latitudeRadians = degreesToRadians(latitude);
    var kaabaLatitudeRadians = degreesToRadians(KAABA_LATITUDE);
    var longitudeDifference = degreesToRadians(KAABA_LONGITUDE - longitude);

    var y = Math.sin(longitudeDifference) * Math.cos(kaabaLatitudeRadians);
    var x = Math.cos(latitudeRadians) * Math.sin(kaabaLatitudeRadians)
        - Math.sin(latitudeRadians) * Math.cos(kaabaLatitudeRadians) * Math.cos(longitudeDifference);
    var bearing = fixAngle(radiansToDegrees(Math.atan2(y, x)));

    return {
        bearing: bearing,
        degrees: bearing,
        direction: directionForBearing(bearing)
    };
}

function directionForBearing(bearing) {
    var directions = [
        "N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE",
        "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"
    ];
    var index = Math.floor(fixAngle(bearing + 11.25) / 22.5);
    return directions[index];
}

function calculatePrayerTimes(options) {
    var settings = options || {};
    var latitude = clamp(numberOr(settings.latitude, 28.6829), -90.0, 90.0);
    var longitude = clamp(numberOr(settings.longitude, 115.8579), -180.0, 180.0);
    var timezoneOffset = numberOr(settings.timezoneOffset, 8.0);
    var methodKey = CALCULATION_METHODS[settings.method] ? settings.method : "MWL";
    var method = CALCULATION_METHODS[methodKey];
    var asrMethod = settings.asrMethod === "Hanafi" ? "Hanafi" : "Standard";
    var asrFactor = asrMethod === "Hanafi" ? 2.0 : 1.0;
    var use24Hour = Boolean(settings.use24Hour);
    var adjustments = settings.adjustments || {};
    var date = settings.date instanceof Date ? settings.date : new Date();
    var parts = datePartsForTimezone(date, timezoneOffset);
    var julianDate = Date.UTC(parts.year, parts.month, parts.day, 12) / 86400000.0 + 2440587.5;
    var sun = sunPosition(julianDate);
    var solarNoon = 12.0 + timezoneOffset - longitude / 15.0 - sun.equationOfTime;
    var sunriseHourOffset = hourAngleForAltitude(-SUNRISE_DEPRESSION, latitude, sun.declination);
    var fajrHourOffset = hourAngleForAltitude(-method.fajrAngle, latitude, sun.declination);
    var ishaHourOffset = method.ishaAngle === undefined
        ? null
        : hourAngleForAltitude(-method.ishaAngle, latitude, sun.declination);
    var asrOffset = asrHourOffset(asrFactor, latitude, sun.declination);

    var rawFajr = fajrHourOffset === null ? null : (solarNoon - fajrHourOffset) * 60.0;
    var rawSunrise = sunriseHourOffset === null ? null : (solarNoon - sunriseHourOffset) * 60.0;
    var rawDhuhr = solarNoon * 60.0;
    var rawAsr = asrOffset === null ? null : (solarNoon + asrOffset) * 60.0;
    var rawMaghrib = sunriseHourOffset === null ? null : (solarNoon + sunriseHourOffset) * 60.0;
    var rawIsha = method.ishaInterval !== undefined
        ? (rawMaghrib === null ? null : rawMaghrib + method.ishaInterval)
        : (ishaHourOffset === null ? null : (solarNoon + ishaHourOffset) * 60.0);

    var minutes = {
        fajr: roundedMinutes(rawFajr, offsetOrZero(adjustments, "fajr")),
        sunrise: roundedMinutes(rawSunrise, 0.0),
        dhuhr: roundedMinutes(rawDhuhr, offsetOrZero(adjustments, "dhuhr")),
        asr: roundedMinutes(rawAsr, offsetOrZero(adjustments, "asr")),
        maghrib: roundedMinutes(rawMaghrib, offsetOrZero(adjustments, "maghrib")),
        isha: roundedMinutes(rawIsha, offsetOrZero(adjustments, "isha"))
    };

    var times = {
        fajr: formatTime(minutes.fajr, use24Hour),
        sunrise: formatTime(minutes.sunrise, use24Hour),
        dhuhr: formatTime(minutes.dhuhr, use24Hour),
        asr: formatTime(minutes.asr, use24Hour),
        maghrib: formatTime(minutes.maghrib, use24Hour),
        isha: formatTime(minutes.isha, use24Hour)
    };

    return {
        dateKey: dateKeyForTimezone(date, timezoneOffset),
        dateLabel: formatDate(date, timezoneOffset),
        method: methodKey,
        methodLabel: methodLabel(methodKey),
        asrMethod: asrMethod,
        asrMethodLabel: asrMethodLabel(asrMethod),
        timezoneOffset: timezoneOffset,
        use24Hour: use24Hour,
        times: times,
        minutes: minutes,
        qibla: calculateQibla(latitude, longitude)
    };
}
