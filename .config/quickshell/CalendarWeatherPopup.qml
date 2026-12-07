pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root

    // ───────────────────────── State & preferences ─────────────────────────
    property var targetScreen: Quickshell.screens[0]
    property string mode: "calendar"          // "calendar" | "weather"
    property int monthOffset: 0
    property real selTs: -1
    property bool clock24: true
    property bool clockSeconds: false
    property bool weekMonday: true
    property var reminders: []

    property real winW: 0
    property real winH: 0

    readonly property real ui: (targetScreen?.height ?? 1080) / 1080
    readonly property real tx: 1.0
    readonly property int panelWidth: Math.round(356 * ui)
    readonly property int panelPad: Math.round(16 * ui)
    readonly property int topGap: Math.round(48 * ui)
    readonly property string remindersPath: Theme.cacheDir + "/calendar-reminders.json"

    // ───────────────────────── Lifecycle ─────────────────────────
    PopupLifecycle {
        id: life
        keepAliveMs: 20000
        sized: root.winW > 0 && root.winH > 0
        onUnmounted: {
            root.winW = 0
            root.winH = 0
        }
    }
    readonly property bool showing: life.showing

    function pickScreen() {
        var mon = Hyprland.focusedMonitor
        if (mon) {
            var scr = Quickshell.screens.find(function (s) { return s.name === mon.name })
            if (scr) root.targetScreen = scr
        }
    }

    function show() {
        pickScreen()
        root.monthOffset = 0
        root.selTs = -1
        life.show()
    }
    function hide() { life.hide() }
    function toggle() { life.showing ? hide() : show() }

    IpcHandler {
        target: "calendar"
        function toggle(): void { root.toggle() }
        function show(): void { root.show() }
        function hide(): void { root.hide() }
        function weather(): void {
            root.mode = "weather"
            root.show()
        }
    }

    SystemClock {
        id: clk
        enabled: life.mounted
        precision: root.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    // ───────────────────────── Local reminders ─────────────────────────
    FileView {
        id: remFile
        path: root.remindersPath
        printErrors: false
        onLoaded: {
            try {
                const arr = JSON.parse(text())
                if (Array.isArray(arr)) {
                    root.reminders = arr.filter(r => r && typeof r.ts === "number" && typeof r.text === "string")
                }
            } catch (e) {
                root.reminders = []
            }
        }
    }

    function saveReminders() {
        remFile.setText(JSON.stringify(root.reminders))
    }

    function parseClock(s) {
        const m = String(s).trim().toLowerCase().match(/^(\d{1,2})(?::(\d{2}))?\s*(am|pm)?$/)
        if (!m) return null
        let h = parseInt(m[1])
        const mi = m[2] !== undefined ? parseInt(m[2]) : 0
        if (mi > 59) return null
        if (m[3]) {
            if (h < 1 || h > 12) return null
            h = (h % 12) + (m[3] === "pm" ? 12 : 0)
        } else if (h > 23) return null
        return { h: h, m: mi }
    }

    function addReminder(dayTs, clockStr, text) {
        const c = parseClock(clockStr)
        const clean = String(text).trim()
        if (!c || clean === "") return false
        const d = new Date(dayTs)
        d.setHours(c.h, c.m, 0, 0)
        const next = root.reminders.slice()
        next.push({ ts: d.getTime(), text: clean, notified: false })
        root.reminders = next
        saveReminders()
        return true
    }

    // ───────────────────────── Popup window ─────────────────────────
    LazyLoader {
        active: life.mounted

        PanelWindow {
            id: win
            screen: root.targetScreen

            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "calendar"
            WlrLayershell.keyboardFocus: root.showing
                ? WlrKeyboardFocus.Exclusive
                : WlrKeyboardFocus.None

            mask: Region {
                id: inputMask
                item: root.showing ? backdrop : null
            }

            function emitMaskChanged() { inputMask.changed() }
            function refreshMask() { Qt.callLater(win.emitMaskChanged) }

            Binding { target: life; property: "sized"; value: win.width > 0 && win.height > 0 }
            Binding { target: life; property: "contentReady"; value: contentCol.height > 0 }
            Binding { target: life; property: "frameWindow"; value: card.Window.window }

            onWidthChanged: { root.winW = width; refreshMask() }
            onHeightChanged: { root.winH = height; refreshMask() }
            Component.onCompleted: {
                root.winW = width
                root.winH = height
                backdrop.forceActiveFocus()
                refreshMask()
            }

            Connections {
                target: life
                function onShowingChanged() {
                    if (life.showing) backdrop.forceActiveFocus()
                    win.refreshMask()
                }
            }

            FocusScope {
                id: backdrop
                anchors.fill: parent
                focus: root.showing

                Keys.onEscapePressed: root.hide()
                Keys.onPressed: function (event) {
                    if (!root.showing) return
                    if (event.key === Qt.Key_PageUp) {
                        root.monthOffset -= 1
                        event.accepted = true
                    } else if (event.key === Qt.Key_PageDown) {
                        root.monthOffset += 1
                        event.accepted = true
                    } else if (event.key === Qt.Key_Home) {
                        root.monthOffset = 0
                        event.accepted = true
                    } else if (event.key === Qt.Key_Tab) {
                        root.mode = (root.mode === "calendar") ? "weather" : "calendar"
                        event.accepted = true
                    }
                }

                // Click outside closes
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.hide()
                }

                PerspectivePanel {
                    id: card
                    x: Math.round((backdrop.width - width) / 2)
                    y: root.topGap
                    width: root.panelWidth + 2 * root.panelPad
                    height: Math.ceil(contentCol.implicitHeight + 2 * root.panelPad)
                    open: life.reveal
                    cacheContent: true
                    prewarm: life.sized && !life.opened
                    tiltStrength: Math.min(Theme.tiltStrength, 4)

                    property bool _remOpen: root.selTs >= 0
                    Connections {
                        target: root
                        function onSelTsChanged() {
                            const open = root.selTs >= 0
                            if (open !== card._remOpen) {
                                card._remOpen = open
                                if (life.reveal) card.kickJelly(open ? 0.045 : -0.04)
                            }
                        }
                        function onRemindersChanged() {
                            if (life.reveal && root.selTs >= 0)
                                card.kickJelly(0.035)
                        }
                    }

                    Behavior on height {
                        enabled: life.reveal
                        NumberAnimation { duration: Theme.animMed; easing.type: Easing.OutBack; easing.overshoot: 1.15 }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Math.round(Theme.radius * root.ui)
                        color: Theme.bg
                        border.width: 1
                        border.color: Theme.alpha(Theme.accentSolid, 0.28)
                    }

                    // Swallow clicks inside the card so backdrop doesn't close
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                    }

                    Column {
                        id: contentCol
                        x: root.panelPad
                        y: root.panelPad
                        width: root.panelWidth
                        spacing: Math.round(10 * root.ui)

                        // ───── Header: segmented Calendar / Weather switcher ─────
                        Item {
                            width: parent.width
                            height: Math.round(28 * root.ui)

                            Rectangle {
                                id: modePill
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                width: modeRow.implicitWidth + Math.round(6 * root.ui)
                                height: Math.round(26 * root.ui)
                                radius: Math.round(Math.min(height / 2, Theme.radius * root.ui))
                                color: Theme.bgPanel
                                border.width: 1
                                border.color: Theme.alpha(Theme.border, 0.7)

                                Row {
                                    id: modeRow
                                    anchors.centerIn: parent
                                    spacing: Math.round(2 * root.ui)

                                    Repeater {
                                        model: [
                                            { id: "calendar", label: "Calendar" },
                                            { id: "weather",  label: "Weather" }
                                        ]
                                        delegate: Rectangle {
                                            id: tabBtn
                                            required property var modelData
                                            readonly property bool active: root.mode === modelData.id
                                            width: tabTxt.implicitWidth + Math.round(18 * root.ui)
                                            height: Math.round(20 * root.ui)
                                            radius: tabMa.pressed
                                                ? Math.max(4, Math.round(height * 0.30))
                                                : Math.round(Math.min(height / 2, (Theme.radius - 2) * root.ui))
                                            scale: tabMa.pressed ? 0.92 : (tabMa.containsMouse ? 1.05 : 1.0)
                                            Behavior on scale { NumberAnimation { duration: Theme.animPop; easing.type: Easing.OutBack; easing.overshoot: Theme.popOvershoot } }
                                            Behavior on radius { NumberAnimation { duration: Theme.animSnap; easing.type: Easing.OutCubic } }
                                            color: active
                                                ? Theme.alpha(Theme.accentSolid, 0.20)
                                                : (tabMa.containsMouse ? Theme.alpha(Theme.text, 0.08) : "transparent")
                                            border.width: active ? 1 : 0
                                            border.color: Theme.alpha(Theme.accentSolid, 0.55)
                                            Behavior on color { ColorAnimation { duration: Theme.animFast } }

                                            Text {
                                                id: tabTxt
                                                anchors.centerIn: parent
                                                text: tabBtn.modelData.label
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Math.round(11 * root.ui)
                                                font.bold: tabBtn.active
                                                color: tabBtn.active ? Theme.accentSolid : Theme.textDim
                                            }
                                            MouseArea {
                                                id: tabMa
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.mode = tabBtn.modelData.id
                                            }
                                        }
                                    }
                                }
                            }

                            Row {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Math.round(6 * root.ui)

                                Rectangle {
                                    visible: root.mode === "calendar" && root.monthOffset !== 0
                                    width: todayTxt.implicitWidth + Math.round(14 * root.ui)
                                    height: Math.round(22 * root.ui)
                                    radius: todayMa.pressed ? Math.round(height * 0.30) : Math.round(Math.min(height / 2, Theme.radius * root.ui))
                                    scale: todayMa.pressed ? 0.90 : (todayMa.containsMouse ? 1.07 : 1.0)
                                    Behavior on scale { NumberAnimation { duration: Theme.animPop; easing.type: Easing.OutBack; easing.overshoot: Theme.popOvershoot } }
                                    Behavior on radius { NumberAnimation { duration: Theme.animSnap; easing.type: Easing.OutCubic } }
                                    color: todayMa.containsMouse
                                        ? Theme.alpha(Theme.accentSolid, 0.22)
                                        : Theme.alpha(Theme.text, 0.08)

                                    Text {
                                        id: todayTxt
                                        anchors.centerIn: parent
                                        text: "Today"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(10 * root.ui)
                                        font.bold: true
                                        color: Theme.accentSolid
                                    }
                                    MouseArea {
                                        id: todayMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.monthOffset = 0
                                    }
                                }

                                Rectangle {
                                    visible: root.mode === "weather"
                                    width: Math.round(22 * root.ui)
                                    height: width
                                    radius: refreshMa.pressed ? Math.round(width * 0.25) : Math.round(width / 3)
                                    scale: refreshMa.pressed ? 0.88 : (refreshMa.containsMouse ? 1.10 : 1.0)
                                    Behavior on scale { NumberAnimation { duration: Theme.animPop; easing.type: Easing.OutBack; easing.overshoot: Theme.popOvershoot } }
                                    Behavior on radius { NumberAnimation { duration: Theme.animSnap; easing.type: Easing.OutCubic } }
                                    color: refreshMa.containsMouse
                                        ? Theme.alpha(Theme.text, 0.16)
                                        : Theme.alpha(Theme.text, 0.08)

                                    Text {
                                        anchors.centerIn: parent
                                        text: "\udb81\udc50"
                                        font.family: Theme.iconFont
                                        font.pixelSize: Math.round(12 * root.ui)
                                        color: Theme.textDim
                                    }
                                    MouseArea {
                                        id: refreshMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: calWidget.refresh()
                                    }
                                }

                                Rectangle {
                                    width: Math.round(22 * root.ui)
                                    height: width
                                    radius: closeMa.pressed ? Math.round(width * 0.25) : Math.round(width / 3)
                                    scale: closeMa.pressed ? 0.88 : (closeMa.containsMouse ? 1.12 : 1.0)
                                    Behavior on scale { NumberAnimation { duration: Theme.animPop; easing.type: Easing.OutBack; easing.overshoot: Theme.popOvershoot } }
                                    Behavior on radius { NumberAnimation { duration: Theme.animSnap; easing.type: Easing.OutCubic } }
                                    color: closeMa.containsMouse
                                        ? Theme.alpha(Theme.text, 0.16)
                                        : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "×"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(14 * root.ui)
                                        color: closeMa.containsMouse ? Theme.text : Theme.textDim
                                    }
                                    MouseArea {
                                        id: closeMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.hide()
                                    }
                                }
                            }
                        }

                        CalendarWeather {
                            id: calWidget
                            width: parent.width
                            ui: root.ui
                            tx: root.tx
                            accent: Theme.accentSolid
                            animMs: Theme.animMed
                            active: root.showing
                            mode: root.mode
                            now: clk.date ?? new Date()
                            weekMonday: root.weekMonday
                            clock24: root.clock24
                            clockSeconds: root.clockSeconds
                            reminders: root.reminders
                            monthOffset: root.monthOffset
                            selTs: root.selTs
                            showDivider: true
                            tryAddReminder: root.addReminder
                            onModeRequested: m => root.mode = m
                            onMonthOffsetRequested: v => root.monthOffset = v
                            onSelTsRequested: v => root.selTs = v
                        }
                    }
                }
            }
        }
    }
}
