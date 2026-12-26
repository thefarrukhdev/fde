import Quickshell
import Quickshell.Io
import QtQuick
import "weatherCodes.js" as Codes

// Current conditions outside, for the automatic Waybar weather mode.
// The location is the one the clock popup already looked up (CalendarWeather.qml
// caches it), so nothing new is detected here. Requests run only while `enabled`.
Scope {
    id: local

    property bool enabled: false

    property int code: -1
    property bool isDay: true
    property real fetchedAt: 0       // ms since epoch, 0 = nothing usable yet

    readonly property bool known: fetchedAt > 0
    readonly property string effect: known ? Codes.effectFor(code, isDay) : ""
    readonly property bool thunder: known && Codes.isThunder(code)
    readonly property string summary: known ? Codes.describe(code) + (isDay ? ", kunduz" : ", tun") : ""

    readonly property int freshMs: 10 * 60 * 1000
    readonly property int refreshMs: 15 * 60 * 1000
    readonly property int retryMs: 2 * 60 * 1000
    readonly property int expireMs: 60 * 60 * 1000   // older data is not trusted
    property bool lastFailed: false

    signal updated()
    signal failed(string reason)     // "location" or "network"

    function isFresh(): bool {
        return Date.now() - fetchedAt < freshMs;
    }

    function fail(reason: string): void {
        lastFailed = true;
        if (Date.now() - fetchedAt > expireMs)
            fetchedAt = 0;
        failed(reason);
    }

    // Coordinates rounded to ~1 km, or null when the cache has none yet.
    function place(): var {
        try {
            const cached = JSON.parse(placeFile.text());
            const lat = cached.lat, lon = cached.lon;
            if (typeof lat !== "number" || typeof lon !== "number"
                    || !(Math.abs(lat) <= 90) || !(Math.abs(lon) <= 180))
                return null;
            return { lat: lat.toFixed(2), lon: lon.toFixed(2) };
        } catch (e) {
            return null;
        }
    }

    function refresh(): void {
        if (request.running)
            return;
        const here = place();
        if (here === null) {
            fail("location");
            return;
        }
        request.command = ["curl", "-sf", "-m", "15",
            "https://api.open-meteo.com/v1/forecast?latitude=" + here.lat + "&longitude=" + here.lon
            + "&current=weather_code,is_day"];
        request.running = true;
    }

    function apply(body: string): void {
        let current;
        try {
            current = JSON.parse(body).current;
        } catch (e) {
            current = null;          // curl -f prints nothing on failure
        }
        if (!current || !Number.isInteger(current.weather_code)
                || (current.is_day !== 0 && current.is_day !== 1)) {
            fail("network");
            return;
        }
        code = current.weather_code;
        isDay = current.is_day === 1;
        fetchedAt = Date.now();
        lastFailed = false;
        updated();
    }

    // After a long pause old conditions must not show while the new ones load.
    function wake(): void {
        if (Date.now() - fetchedAt > expireMs)
            fetchedAt = 0;
        if (!isFresh())
            refresh();
    }

    onEnabledChanged: if (enabled) wake()
    Component.onCompleted: if (enabled) wake()

    FileView {
        id: placeFile
        path: Theme.cacheDir + "/weather-panel.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }

    Process {
        id: request
        stdout: StdioCollector {
            onStreamFinished: local.apply(this.text)
        }
    }

    Timer {
        interval: local.lastFailed ? local.retryMs : local.refreshMs
        repeat: true
        running: local.enabled
        onTriggered: local.refresh()
    }
}
