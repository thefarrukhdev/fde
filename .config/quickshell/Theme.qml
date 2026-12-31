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
    readonly property int animSnap: 120
    readonly property int animPop: 165
    readonly property int animMed: 200
    readonly property int animSlow: 280
    // Google Stitch's menu cascade (Material 3): rows rise into place one after another.
    readonly property int animCascade: 200
    readonly property int animStagger: 20
    readonly property var curveCascade: [0, 0, 0, 1, 1, 1]
    readonly property real popOvershoot: 1.5
    readonly property real softOvershoot: 1.25
    readonly property real panelOvershoot: 1.35
    property real motionScale: 1.0
    property real jelly: 1.0

    readonly property int textSizeTitle: 18
    readonly property int textSizeSection: 15
    readonly property int textSizeGroup: 12
    readonly property int textSizeBody: 11
    readonly property int textSizeSmall: 10

    property real bgAlpha: 0.96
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

    function solid(c, pct) {
        return Qt.rgba(c.r, c.g, c.b, Math.max(0, Math.min(1, pct / 100)))
    }

    function fade(c, pct) {
        return Qt.rgba(c.r, c.g, c.b, c.a * Math.max(0, Math.min(1, pct / 100)))
    }

    function clampInt(v, lo, hi) {
        return Math.max(lo, Math.min(hi, Math.round(v)))
    }

    function cellW(p) {
        if (!p) return 0
        if (p.columns !== undefined && p.columns > 1 && p.columnSpacing !== undefined)
            return Math.floor((p.width - (p.columns - 1) * p.columnSpacing) / p.columns)
        return p.width
    }

    function focusStep(item, forward) {
        var n = item.nextItemInFocusChain(forward)
        if (n && n.activeFocusOnTab)
            n.forceActiveFocus(forward ? Qt.TabFocusReason : Qt.BacktabFocusReason)
    }

    function ensureVisible(item, margin) {
        var f = item.parent
        while (f && !(f.contentY !== undefined && f.contentHeight !== undefined))
            f = f.parent
        if (!f)
            return
        var p = item.mapToItem(f.contentItem, 0, 0)
        var top = p.y - margin
        var bottom = p.y + item.height + margin / 2
        var maxY = Math.max(0, f.contentHeight - f.height)
        if (top < f.contentY)
            f.contentY = Math.max(0, top)
        else if (bottom > f.contentY + f.height)
            f.contentY = Math.min(maxY, bottom - f.height)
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
