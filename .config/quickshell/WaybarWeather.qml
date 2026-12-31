import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland
import QtQuick

// Weather and charge signals drawn only inside the horizontal Waybar strip.
// Toggle: qs ipc call weather snow   (SUPER+ALT+N)
//         qs ipc call weather rain   (SUPER+ALT+R), with occasional lightning
//         qs ipc call weather stars  (SUPER+ALT+Y)
//         qs ipc call weather aurora (SUPER+ALT+U)
//         qs ipc call weather auto   (SUPER+ALT+A), follows the weather outside
//         qs ipc call weather fireworks: one minute of fireworks; runs by itself at New Year
// Weather is drawn by shaders/weather.frag on the GPU, the CPU only advances the
// clock; it is unloaded on battery and while the user is away.
// A one-shot wave sweeps the bar when the charger is plugged in, and on
// `qs ipc call weather pulse low` (sent by the battery notification daemon).
Scope {
    id: root

    readonly property int snowFrameMs: 50      // 20 fps
    readonly property int rainFrameMs: 42      // 24 fps
    readonly property int starFrameMs: 100     // 10 fps: twinkling is slow...
    readonly property int meteorFrameMs: 33    // ...except while a shooting star crosses
    readonly property int auroraFrameMs: 66    // 15 fps
    readonly property int fireworkFrameMs: 33  // 30 fps, for one minute a year
    readonly property real meteorPeriod: 9     // s; must divide the hourly clock wrap
    readonly property real meteorSeconds: 0.9
    readonly property int idleSeconds: 180

    // Effect name -> `kind` uniform of weather.frag.
    readonly property var kinds: ({ snow: 0, rain: 1, stars: 2, aurora: 3, fireworks: 4 })
    readonly property var modes: ["snow", "rain", "stars", "aurora", "auto"]
    readonly property var waves: ({
        charging: { color: "#4ade80", sweeps: 1 },
        low: { color: "#facc15", sweeps: 2 }
    })

    property string mode: ""                   // "" (off) or one of root.modes
    property string wave: ""                   // "" or a key of root.waves
    property bool announce: false              // report the next forecast after "auto"
    property bool armed: false                 // ignore UPower's initial values
    property bool festive: false               // fireworks over whatever else is on
    property int celebratedYear: 0

    readonly property string effect: festive ? "fireworks" : mode === "auto" ? local.effect : mode
    // Chosen by hand, rain has lightning; outside, only a real thunderstorm does.
    readonly property bool lightning: mode !== "auto" || local.thunder
    readonly property bool present: !UPower.onBattery && !away.isIdle
    // Fireworks ignore battery and idle: nobody touches the keyboard at midnight.
    readonly property bool showWeather: festive || (effect !== "" && present)
    readonly property bool needed: showWeather || wave !== ""

    // Monitor name -> geometry of the visible horizontal Waybar on it.
    property var bars: ({})

    function frameMs(effect: string, time: real): int {
        switch (effect) {
        case "snow":
            return snowFrameMs;
        case "stars":
            return time % meteorPeriod < meteorSeconds ? meteorFrameMs : starFrameMs;
        case "aurora":
            return auroraFrameMs;
        case "fireworks":
            return fireworkFrameMs;
        default:
            return rainFrameMs;
        }
    }

    function notify(title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-t", "4000", title, body]);
    }

    // Selecting the current mode turns it off, selecting another one switches.
    function select(next: string): void {
        const chosen = mode === next ? "" : next;
        // Set before `mode`: enabling LocalWeather can fail synchronously.
        announce = chosen === "auto" && !UPower.onBattery;
        mode = chosen;
        store.setText(JSON.stringify({ mode: mode }));
        if (mode !== "" && UPower.onBattery)
            notify("Waybar ob-havosi pauzada", "Batareyadasiz: quvvat ulanganda chiqadi");
        else if (announce && local.isFresh())
            announceWeather();
    }

    function announceWeather(): void {
        announce = false;
        const names = { snow: "qor yog'adi", rain: "yomg'ir yog'adi", stars: "yulduzli tun" };
        notify("Avto ob-havo: " + local.summary,
               "Waybar'da " + (names[local.effect] ?? "hozircha effekt yo'q"));
    }

    function celebrate(): void {
        festive = true;
        festiveTimer.restart();
    }

    // The first minutes of 1 January, so a late wake or shell restart still counts.
    function checkNewYear(): void {
        const now = clock.date;
        const year = now.getFullYear();
        if (now.getMonth() !== 0 || now.getDate() !== 1 || now.getHours() !== 0
                || now.getMinutes() >= 5 || celebratedYear === year)
            return;
        celebratedYear = year;
        celebrate();
        notify("Yangi yil muborak! 🎆", year + "-yil omad va zo'r loyihalar olib kelsin");
    }

    function pulse(name: string): void {
        if (!(name in waves))
            return;
        wave = "";          // restarts a wave that is already running
        wave = name;
        waveTimeout.restart();
    }

    // The chosen mode survives shell restarts and reboots.
    Component.onCompleted: {
        checkNewYear();
        try {
            const saved = JSON.parse(store.text()).mode;
            if (modes.includes(saved))
                mode = saved;
        } catch (e) {
            // first run: nothing saved yet
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
        onDateChanged: root.checkNewYear()
    }

    Timer {
        id: festiveTimer
        interval: 60000
        onTriggered: root.festive = false
    }

    FileView {
        id: store
        path: Quickshell.statePath("waybar-weather.json")
        blockLoading: true
        printErrors: false
    }

    IdleMonitor {
        id: away
        enabled: root.mode !== ""
        timeout: root.idleSeconds
    }

    LocalWeather {
        id: local
        enabled: root.mode === "auto" && root.present
        onUpdated: if (root.announce) root.announceWeather()
        onFailed: reason => {
            if (!root.announce)
                return;
            root.announce = false;
            root.notify("Avto ob-havo ishlamadi", reason === "location"
                ? "Joylashuv yo'q: waybar'dagi soatni bosib ob-havoni bir marta oching"
                : "Ob-havo olinmadi, internetni tekshiring");
        }
    }

    Timer {
        interval: 3000
        running: true
        onTriggered: root.armed = true
    }

    Connections {
        target: UPower
        function onOnBatteryChanged(): void {
            if (root.armed && !UPower.onBattery)
                root.pulse("charging");
        }
    }

    // Clears a wave that no window could draw (Waybar hidden or vertical).
    Timer {
        id: waveTimeout
        interval: 5000
        onTriggered: root.wave = ""
    }

    IpcHandler {
        target: "weather"
        function snow(): void { root.select("snow") }
        function rain(): void { root.select("rain") }
        function stars(): void { root.select("stars") }
        function aurora(): void { root.select("aurora") }
        function auto(): void { root.select("auto") }
        function fireworks(): void { root.celebrate() }
        function pulse(name: string): void { root.pulse(name) }
        function status(): string {
            const outside = root.mode !== "auto" ? ""
                : ` weather=${local.known ? local.code + (local.isDay ? "/day" : "/night") : "unknown"}`;
            return `mode=${root.mode || "off"} effect=${root.effect || "none"}${outside}`
                + ` onBattery=${UPower.onBattery} idle=${away.isIdle}`;
        }
    }

    // Follow Waybar: it can be hidden (moved off the top layer), switched to
    // the vertical layout, or restarted.
    function update(json: string): void {
        let monitors;
        try {
            monitors = JSON.parse(json);
        } catch (e) {
            console.warn("WaybarWeather: cannot parse hyprctl output:", e);
            return;
        }
        const next = {};
        let restarted = false;
        for (const [name, info] of Object.entries(monitors)) {
            const bar = (info.levels["2"] ?? []).find(l => l.namespace === "waybar" && l.w > l.h);
            if (!bar)
                continue;
            if (root.bars[name] && root.bars[name].address !== bar.address)
                restarted = true;
            next[name] = { address: bar.address, x: bar.x, y: bar.y, w: bar.w, h: bar.h };
        }
        // A restarted Waybar maps above us: unmap now and remap right after.
        const value = restarted ? {} : next;
        if (JSON.stringify(value) !== JSON.stringify(root.bars))
            root.bars = value;
        if (restarted)
            requery.restart();
    }

    // Geometry goes stale while nothing is drawn: wait for a new answer.
    onNeededChanged: if (!needed) bars = {}

    Process {
        id: layerQuery
        command: ["hyprctl", "layers", "-j"]
        stdout: StdioCollector {
            onStreamFinished: root.update(this.text)
        }
    }

    // Layers opening or closing are reported at once...
    Connections {
        target: Hyprland
        enabled: root.needed
        function onRawEvent(event: HyprlandEvent): void {
            if (event.name === "openlayer" || event.name === "closelayer")
                requery.restart();
        }
    }

    Timer {
        id: requery
        interval: 200
        onTriggered: layerQuery.running = true
    }

    // ...but hiding Waybar only moves it to another level, so poll slowly too.
    Timer {
        interval: 3000
        repeat: true
        running: root.needed
        triggeredOnStart: true
        onTriggered: layerQuery.running = true
    }

    Variants {
        model: Quickshell.screens

        LazyLoader {
            id: loader
            required property var modelData
            readonly property var bar: root.bars[modelData.name] ?? null

            active: root.needed && bar !== null

            PanelWindow {
                screen: loader.modelData
                anchors { top: true; left: true }
                margins {
                    left: loader.bar ? loader.bar.x - loader.modelData.x : 0
                    top: loader.bar ? loader.bar.y - loader.modelData.y : 0
                }
                implicitWidth: loader.bar?.w ?? 1
                implicitHeight: loader.bar?.h ?? 1
                exclusionMode: ExclusionMode.Ignore
                color: "transparent"
                mask: Region {}   // clicks pass through to Waybar

                // Top (not Overlay), so fullscreen windows cover it like Waybar.
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "waybar-weather"
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

                ShaderEffect {
                    id: sky
                    anchors.fill: parent
                    visible: root.showWeather

                    // Uniforms of weather.frag (names must match).
                    property real time: 0
                    property real kind: root.kinds[root.effect] ?? 0
                    property real lightningOn: root.lightning ? 1 : 0
                    property real meteorPeriod: root.meteorPeriod
                    property real meteorSeconds: root.meteorSeconds
                    property vector2d resolution: Qt.vector2d(width, height)

                    fragmentShader: Qt.resolvedUrl("shaders/weather.frag.qsb")

                    Timer {
                        interval: root.frameMs(root.effect, sky.time)
                        repeat: true
                        running: root.showWeather
                        // Wrapped hourly to keep float precision in the shader.
                        onTriggered: sky.time = (sky.time + interval / 1000) % 3600
                    }
                }

                // Charge wave: a soft band with its bright edge leading.
                Rectangle {
                    id: band
                    readonly property var style: root.waves[root.wave] ?? null
                    readonly property color tint: style?.color ?? "black"
                    readonly property color clear: Qt.rgba(tint.r, tint.g, tint.b, 0)

                    visible: style !== null
                    width: 360
                    height: parent.height
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: band.clear }
                        GradientStop { position: 0.85; color: Qt.rgba(band.tint.r, band.tint.g, band.tint.b, 0.5) }
                        GradientStop { position: 1.0; color: band.clear }
                    }

                    NumberAnimation on x {
                        running: band.visible
                        from: -band.width
                        to: loader.bar?.w ?? 0
                        duration: 1400
                        loops: band.style?.sweeps ?? 1
                        easing.type: Easing.InOutSine
                        onFinished: root.wave = ""
                    }
                }
            }
        }
    }
}
