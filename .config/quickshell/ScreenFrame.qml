import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Screen frame for the Waybar "left" mode (Caelestia-style): the bar colour continues as a thin
// frame along the top, right and bottom edges, and the work area is cut out with rounded corners.
// Click-through; hidden under fullscreen windows (Top layer); hidden entirely in "top" bar mode.
//
// Keep these in sync with the Hyprland config:
//   thickness = general.gaps_out      (~/.config/hypr/conf/settings.lua)
//   radius    = decoration.rounding   (same file)
//   power     = decoration.rounding_power
//   barWidth  = "width" in ~/.config/waybar/modes/left/config
Scope {
    id: root

    readonly property int barWidth: 58
    readonly property int thickness: 9
    readonly property real radius: 14
    readonly property real power: 3.5
    readonly property int cornerSteps: 28

    // "left" | "top", written by ~/.config/hypr/scripts/bar_mode.sh
    property string mode: "top"

    FileView {
        path: Quickshell.env("HOME") + "/.cache/fde/bar-mode"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const m = text().trim().split(/\s+/)[0]
            root.mode = (m === "left") ? "left" : "top"
        }
        onLoadFailed: root.mode = "top"
    }

    // Corner of a superellipse |x|^n + |y|^n = r^n, matching Hyprland's rounding_power.
    function corner(cx, cy, sx, sy, from, to) {
        const pts = []
        const e = 2 / root.power
        for (let i = 0; i <= root.cornerSteps; i++) {
            const a = from + (to - from) * (i / root.cornerSteps)
            pts.push(Qt.point(
                cx + sx * root.radius * Math.pow(Math.max(0, Math.cos(a)), e),
                cy + sy * root.radius * Math.pow(Math.max(0, Math.sin(a)), e)))
        }
        return pts
    }

    // Clockwise outline of the cut-out inside a w x h window.
    function cutout(w, h) {
        const t = root.thickness
        const r = root.radius
        const q = Math.PI / 2
        return [].concat(
            corner(t + r,     t + r,     -1, -1, 0, q),   // top-left
            corner(w - t - r, t + r,      1, -1, q, 0),   // top-right
            corner(w - t - r, h - t - r,  1,  1, 0, q),   // bottom-right
            corner(t + r,     h - t - r, -1,  1, q, 0)    // bottom-left
        )
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData

            screen: modelData
            visible: root.mode === "left"
            color: "transparent"

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            margins.left: root.barWidth   // never overlap the Waybar rail

            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "screenframe"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}               // empty input region: fully click-through

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: Qt.rgba(Theme._bgBase.r, Theme._bgBase.g, Theme._bgBase.b, 1)
                    strokeWidth: -1
                    fillRule: ShapePath.OddEvenFill

                    PathPolyline {
                        path: [
                            Qt.point(0, 0),
                            Qt.point(win.width, 0),
                            Qt.point(win.width, win.height),
                            Qt.point(0, win.height)
                        ]
                    }
                    PathPolyline {
                        path: root.cutout(win.width, win.height)
                    }
                }
            }
        }
    }
}
