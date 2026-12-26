import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import Quickshell.Widgets

// Map of the touchpad zones, shown while Super is held (bound in ~/.config/hypr/conf/keybinds.lua).
// Display only: ~/.config/hypr/scripts/touchpad-edges.py does the work. The zone sizes below
// mirror its settings; the buttons come from the shared touchpad-buttons.json.
Scope {
    id: root

    readonly property real mm: 6.6            // pixels per touchpad millimetre
    readonly property real padW: 101 * mm
    readonly property real padH: 52 * mm
    readonly property real edge: 8 * mm       // EDGE_MM
    readonly property real strip: 10 * mm     // STRIP_MM
    readonly property int holdMs: 400
    readonly property int maxShownMs: 10000   // in case a key release is ever missed

    readonly property int gap: 6              // space around each tile
    readonly property int tileRadius: Theme.radius - 4

    property bool shown: false
    property int flashed: -1
    property var buttons: []

    function hide(): void {
        holdTimer.stop()
        shown = false
    }

    GlobalShortcut {
        name: "touchpadPanel"
        description: "Show the touchpad map while held"
        onPressed: holdTimer.restart()
        onReleased: root.hide()
    }
    GlobalShortcut {
        name: "touchpadPanelCancel"
        description: "Hide the touchpad map: Super is part of a shortcut"
        onPressed: root.hide()
    }

    IpcHandler {
        target: "touchpad"
        function show(): void { root.shown = true }
        function hide(): void { root.hide() }
        function flash(index: int): void { root.flashed = index; flashTimer.restart() }
    }

    Timer { id: holdTimer; interval: root.holdMs; onTriggered: root.shown = true }
    Timer { id: flashTimer; interval: 350; onTriggered: root.flashed = -1 }
    Timer { interval: root.maxShownMs; running: root.shown; onTriggered: root.hide() }

    FileView {
        path: Quickshell.env("HOME") + "/.config/hypr/touchpad-buttons.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const parsed = JSON.parse(text())
                root.buttons = Array.isArray(parsed) ? parsed : []
            } catch (e) {
                console.warn("TouchpadMap: malformed touchpad-buttons.json: " + e)
            }
        }
    }

    // ---- live values (only followed while the panel is up) ----
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property real volume: sink?.audio?.volume ?? 0
    PwObjectTracker { objects: [root.sink] }

    readonly property string backlight: "/sys/class/backlight/intel_backlight/"
    property real brightNow: 0
    property real brightMax: 0
    readonly property real brightness: brightMax > 0 ? brightNow / brightMax : 0
    FileView { path: root.backlight + "max_brightness"; onLoaded: root.brightMax = Number(text()) || 0 }
    FileView { id: brightFile; path: root.backlight + "brightness"; onLoaded: root.brightNow = Number(text()) || 0 }

    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property bool timed: (player?.lengthSupported ?? false) && (player?.positionSupported ?? false) && player.length > 0

    Timer {
        interval: 150
        repeat: true
        running: root.shown
        triggeredOnStart: true
        onTriggered: {
            brightFile.reload()
            if (root.timed)
                root.player.positionChanged()   // MPRIS does not announce progress by itself
        }
    }

    function clock(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds))
        const pad2 = n => String(n).padStart(2, "0")
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60
        return h > 0 ? `${h}:${pad2(m)}:${pad2(s % 60)}` : `${m}:${pad2(s % 60)}`
    }

    component Glyph: Text {
        color: Theme.text
        font.family: Theme.iconFont
        font.pixelSize: 22
        horizontalAlignment: Text.AlignHCenter
    }
    component Label: Text {
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: 12
        textFormat: Text.PlainText
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
    }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        visible: root.shown || pad.opacity > 0
        color: "transparent"
        anchors.bottom: true
        margins.bottom: 40
        implicitWidth: root.padW
        implicitHeight: root.padH + 12   // room for the entrance
        exclusionMode: ExclusionMode.Ignore
        mask: Region {}   // click-through

        // Overlay, so it also shows above a fullscreen video.
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "touchpad-panel"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Rectangle {
            id: pad
            width: root.padW
            height: root.padH
            y: root.shown ? 0 : 12
            radius: Theme.radius + 2
            color: Theme.alpha(Theme._bgBase, 1)   // solid: text behind must not show through
            border { width: 1; color: Theme.border }
            opacity: root.shown ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.animSnap } }
            Behavior on y { NumberAnimation { duration: Theme.animMed; easing.type: Easing.OutCubic } }

            // Top strip: buttons. Each tile sits inside its real touch zone.
            Row {
                id: buttonRow
                width: parent.width
                height: root.strip

                Repeater {
                    model: root.buttons
                    Item {
                        id: cell
                        required property var modelData
                        required property int index
                        readonly property bool lit: root.flashed === index
                        width: buttonRow.width / root.buttons.length
                        height: buttonRow.height

                        Rectangle {
                            anchors {
                                fill: parent
                                topMargin: root.gap
                                leftMargin: cell.index === 0 ? root.gap : root.gap / 2
                                rightMargin: cell.index === root.buttons.length - 1 ? root.gap : root.gap / 2
                            }
                            radius: root.tileRadius
                            color: cell.lit ? Theme.accentSolid : Theme.bgCard
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }

                            Column {
                                anchors.centerIn: parent
                                spacing: 1
                                Glyph {
                                    width: cell.width - 16
                                    text: cell.modelData.icon ?? ""
                                    color: cell.lit ? Theme._bgBase : Theme.text
                                }
                                Label {
                                    width: cell.width - 16
                                    text: cell.modelData.label ?? ""
                                    color: cell.lit ? Theme._bgBase : Theme.textDim
                                }
                            }
                        }
                    }
                }
            }

            TouchpadLevel {
                x: root.gap
                y: root.strip + root.gap
                width: root.edge - root.gap
                height: parent.height - 2 * root.strip - 2 * root.gap
                value: root.volume
                off: root.muted
                glyph: String.fromCodePoint(root.muted ? 0xF075F : 0xF057E)
            }
            TouchpadLevel {
                x: parent.width - root.edge
                y: root.strip + root.gap
                width: root.edge - root.gap
                height: parent.height - 2 * root.strip - 2 * root.gap
                value: root.brightness
                glyph: String.fromCodePoint(0xF00DF)
            }

            // Middle: what the player buttons act on
            Row {
                id: media
                readonly property real room: parent.width - 2 * root.edge - 48
                visible: root.player !== null
                anchors.centerIn: parent
                spacing: 18

                ClippingRectangle {
                    id: cover
                    visible: art.status === Image.Ready
                    height: 92
                    width: Math.min(164, height * Math.max(1, art.implicitWidth / Math.max(1, art.implicitHeight)))
                    radius: root.tileRadius
                    color: Theme.bgCard
                    Image {
                        id: art
                        anchors.fill: parent
                        source: root.player?.trackArtUrl ?? ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(media.room - (cover.visible ? cover.width + media.spacing : 0),
                                    Math.max(title.implicitWidth, artist.implicitWidth))
                    spacing: 6
                    Label {
                        id: title
                        width: parent.width
                        text: root.player ? (root.player.trackTitle || root.player.identity) : ""
                        font { pixelSize: 16; weight: Font.Bold }
                        horizontalAlignment: Text.AlignLeft
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                    }
                    Label {
                        id: artist
                        width: parent.width
                        visible: text !== ""
                        text: [root.player?.isPlaying ? "" : "Pauzada", root.player?.trackArtist ?? ""].filter(s => s).join(" \u00b7 ")
                        color: Theme.textDim
                        font.pixelSize: 13
                        horizontalAlignment: Text.AlignLeft
                    }
                }
            }
            Label {
                visible: root.player === null
                anchors.centerIn: parent
                text: "Hozir hech narsa ijro etilmayapti"
                color: Theme.textFaint
                font.pixelSize: 13
            }

            // Bottom strip: seek
            Item {
                x: root.edge / 2 - 11
                y: parent.height - root.strip
                width: parent.width - 2 * x
                height: root.strip
                opacity: root.timed ? 1 : 0.4

                Glyph {
                    id: back
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                    text: String.fromCodePoint(0xF11F9)
                }
                Label {
                    id: now
                    anchors { left: back.right; leftMargin: 18; verticalCenter: parent.verticalCenter }
                    text: root.timed ? root.clock(root.player.position) : "0:00"
                    font { pixelSize: 14; weight: Font.Bold }
                }
                Rectangle {
                    anchors {
                        left: now.right; leftMargin: 14
                        right: total.left; rightMargin: 14
                        verticalCenter: parent.verticalCenter
                    }
                    height: 6
                    radius: 3
                    color: Theme.border
                    Rectangle {
                        width: root.timed ? parent.width * Math.max(0, Math.min(1, root.player.position / root.player.length)) : 0
                        height: parent.height
                        radius: 3
                        color: Theme.accentSolid
                    }
                }
                Label {
                    id: total
                    anchors { right: ahead.left; rightMargin: 18; verticalCenter: parent.verticalCenter }
                    text: root.timed ? root.clock(root.player.length) : "0:00"
                    color: Theme.textDim
                    font.pixelSize: 14
                }
                Glyph {
                    id: ahead
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: String.fromCodePoint(0xF11F8)
                }
            }
        }
    }
}

