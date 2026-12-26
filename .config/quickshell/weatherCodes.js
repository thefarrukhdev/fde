.pragma library

// WMO weather interpretation codes, as returned by Open-Meteo in `weather_code`.

function isThunder(code) {
    return code >= 95 && code <= 99;
}

// Drizzle, rain, showers and thunderstorms.
function isRain(code) {
    return (code >= 51 && code <= 67) || (code >= 80 && code <= 82) || isThunder(code);
}

function isSnow(code) {
    return (code >= 71 && code <= 77) || code === 85 || code === 86;
}

// Waybar effect that matches the weather outside, "" when nothing should be drawn.
function effectFor(code, isDay) {
    if (isSnow(code))
        return "snow";
    if (isRain(code))
        return "rain";
    // Clear to partly cloudy night.
    if (!isDay && code >= 0 && code <= 2)
        return "stars";
    return "";
}

// Short Uzbek description for notifications.
function describe(code) {
    if (code === 0)
        return "ochiq";
    if (code === 1)
        return "asosan ochiq";
    if (code === 2)
        return "qisman bulutli";
    if (code === 3)
        return "bulutli";
    if (code === 45 || code === 48)
        return "tuman";
    if (code >= 51 && code <= 57)
        return "mayda yomg'ir";
    if (code >= 61 && code <= 67)
        return "yomg'ir";
    if (isSnow(code))
        return "qor";
    if (code >= 80 && code <= 82)
        return "jala";
    if (isThunder(code))
        return "momaqaldiroq";
    return "noma'lum";
}
