const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const enginePath = path.join(__dirname, "..", "org.nizar.prayertimes", "contents", "ui", "prayerCalc.js");
let source = fs.readFileSync(enginePath, "utf8").replace(/\.pragma\s+library/, "");
const context = {
    // Share the host Date realm so the fixed test date is actually used by
    // the calculation engine instead of falling back to `new Date()`.
    Date
};
vm.createContext(context);
vm.runInContext(source, context);

const base = {
    latitude: 28.6829,
    longitude: 115.8579,
    timezoneOffset: 8.0,
    method: "MWL",
    asrMethod: "Standard",
    use24Hour: false,
    date: new Date(Date.UTC(2026, 11, 18, 0, 0)),
    adjustments: {}
};

const mwl = context.calculatePrayerTimes(base);
assert.deepEqual(JSON.parse(JSON.stringify(mwl.minutes)), {
    fajr: 339,
    sunrise: 424,
    dhuhr: 733,
    asr: 904,
    maghrib: 1043,
    isha: 1122
});
assert.equal(mwl.times.fajr, "5:39 AM");
assert.equal(mwl.times.isha, "6:42 PM");
assert.equal(mwl.methodLabel, "MWL");
assert.equal(mwl.asrMethodLabel, "Standard");
assert.ok(Math.abs(mwl.qibla.bearing - 283.241166536956) < 0.000001);
assert.equal(mwl.qibla.direction, "WNW");

const hanafi = context.calculatePrayerTimes({ ...base, asrMethod: "Hanafi" });
assert.ok(hanafi.minutes.asr > mwl.minutes.asr);
assert.equal(hanafi.asrMethodLabel, "Hanafi");

const ummAlQura = context.calculatePrayerTimes({ ...base, method: "UmmAlQura" });
assert.equal(ummAlQura.minutes.isha, (ummAlQura.minutes.maghrib + 90) % 1440);

const adjusted = context.calculatePrayerTimes({
    ...base,
    adjustments: { fajr: 5, dhuhr: -2, asr: 1, maghrib: -1, isha: 3 }
});
assert.equal(adjusted.minutes.fajr, (mwl.minutes.fajr + 5) % 1440);
assert.equal(adjusted.minutes.dhuhr, (mwl.minutes.dhuhr - 2 + 1440) % 1440);
assert.equal(adjusted.minutes.asr, mwl.minutes.asr + 1);
assert.equal(adjusted.minutes.maghrib, (mwl.minutes.maghrib - 1 + 1440) % 1440);
assert.equal(adjusted.minutes.isha, (mwl.minutes.isha + 3) % 1440);

const twentyFourHour = context.calculatePrayerTimes({ ...base, use24Hour: true });
assert.match(twentyFourHour.times.fajr, /^\d{2}:\d{2}$/);
assert.equal(twentyFourHour.times.fajr, "05:39");

console.log("Prayer calculation tests passed.");
