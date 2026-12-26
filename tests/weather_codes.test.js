// Run: node tests/weather_codes.test.js
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");

// weatherCodes.js is a QML library: drop the pragma and evaluate the rest.
const source = fs
    .readFileSync(path.join(__dirname, "..", ".config", "quickshell", "weatherCodes.js"), "utf8")
    .replace(/^\.pragma library$/m, "");
const { effectFor, isThunder, describe } = new Function(
    `${source}; return { effectFor, isThunder, describe };`,
)();

// Every WMO code Open-Meteo returns -> [effect by day, effect by night].
const table = {
    0: ["", "stars"], 1: ["", "stars"], 2: ["", "stars"], 3: ["", ""], 45: ["", ""], 48: ["", ""],
    51: ["rain", "rain"], 53: ["rain", "rain"], 55: ["rain", "rain"], 56: ["rain", "rain"],
    57: ["rain", "rain"], 61: ["rain", "rain"], 63: ["rain", "rain"], 65: ["rain", "rain"],
    66: ["rain", "rain"], 67: ["rain", "rain"], 71: ["snow", "snow"], 73: ["snow", "snow"],
    75: ["snow", "snow"], 77: ["snow", "snow"], 80: ["rain", "rain"], 81: ["rain", "rain"],
    82: ["rain", "rain"], 85: ["snow", "snow"], 86: ["snow", "snow"], 95: ["rain", "rain"],
    96: ["rain", "rain"], 99: ["rain", "rain"],
};

for (const [key, [day, night]] of Object.entries(table)) {
    const code = Number(key);
    assert.equal(effectFor(code, true), day, `day ${code}`);
    assert.equal(effectFor(code, false), night, `night ${code}`);
    assert.equal(isThunder(code), code >= 95, `thunder ${code}`);
    assert.notEqual(describe(code), "noma'lum", `description of ${code}`);
}
assert.equal(effectFor(-1, false), "", "an unknown code draws nothing");
assert.equal(describe(-1), "noma'lum");

console.log(`ok: ${Object.keys(table).length} weather codes, day and night`);
