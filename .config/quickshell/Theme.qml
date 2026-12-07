pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    // ---- Midnight Slate tokens -------------------------------------------
    property int radius: 12
    property real tiltStrength: 7
    property real settingsScale: 1.0
    property bool settingsBorder: true
    property string fontFamily: "JetBrainsMono Nerd Font"
    property string iconFont: "JetBrainsMono Nerd Font"

    readonly property int animFast: 100
    readonly property int animMed: 200
    readonly property int animSlow: 280

    readonly property int textSizeTitle: 18
    readonly property int textSizeSection: 15
    readonly property int textSizeGroup: 12
    readonly property int textSizeBody: 11
    readonly property int textSizeSmall: 10

    property real bgAlpha: 0.84
    property real borderOpacity: 1.0

    // ---- Runtime cache dir (~/.cache/fde/quickshell) ---------------------
    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/fde/quickshell"

    property Process mkCacheDir: Process {
        command: ["mkdir", "-p", root.cacheDir]
        running: true
    }

    // ---- Palette (Midnight Slate + optional hyprquickpaper/theme.json) ---
    property var palette: ({})

    property color _bgBase: palette.bg || palette.background || palette.surface || "#111318"
    property color bg: alpha(_bgBase, bgAlpha)
    property color bgPanel: palette.bgPanel || palette.surface_container_low || "#181a20"
    property color bgCard: palette.bgCard || palette.surface_container || "#1e1f25"
    property color text: palette.text || palette.on_surface || "#e2e2e9"
    property color textDim: palette.textDim || palette.on_surface_variant || "#c4c6d0"
    property color textFaint: palette.textFaint || palette.outline || "#8e9099"
    property color accentSolid: palette.accent || palette.primary || "#adc6ff"
    property color accent: alpha(accentSolid, borderOpacity)
    property color accent2: palette.accent2 || palette.secondary || "#bfc6dc"
    property color border: palette.border || palette.outline_variant || "#44474f"
    property color borderAccent: palette.borderAccent || palette.primary_container || "#2b4678"
    property color danger: palette.danger || palette.error || "#ffb4ab"
    property color ok: palette.ok || "#a6e3a1"
    property color trackBg: palette.trackBg || palette.surface_container_high || "#282a2f"

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a)
    }

    property FileView themeFile: FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell/hyprquickpaper/theme.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const parsed = JSON.parse(text())
                if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
                    root.palette = parsed
                }
            } catch (e) {
                console.warn("Theme.qml: malformed hyprquickpaper/theme.json: " + e)
            }
        }
    }
}
