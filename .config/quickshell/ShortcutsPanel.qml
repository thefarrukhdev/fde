pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

// Help panel: every shortcut of keybinds.lua, searchable, runnable by click or Enter.
// Toggle: qs ipc call shortcuts toggle   (SUPER+/)
// The rows come from ~/.config/hypr/scripts/shortcuts.lua, so the list cannot go stale.
Scope {
    id: root

    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/scripts/shortcuts.lua"
    readonly property string uiFont: "Fira Sans"
    // Categories in the order they are listed; unknown ones follow.
    readonly property var order: ["Ob-havo", "Ko'rinish", "Ilovalar", "Vositalar", "Skrinshot",
        "Oynalar", "Ish stollari", "Tizim", "Tugmalar"]

    property string weatherMode: ""      // bound by shell.qml to the active weather effect
    property bool showing: false
    property var targetScreen: Quickshell.screens[0]
    property var rows: []
    property bool loaded: false
    property string error: ""
    property string query: ""
    property int index: 0
    property var pointerAt: null
    property bool cascading: false
    readonly property int cascadeRows: 12
    property string pending: ""          // command waiting for the panel to be gone

    readonly property var shown: {
        const q = root.query.trim().toLowerCase()
        return q === "" ? root.rows : root.rows.filter(r => r.search.indexOf(q) !== -1)
    }
    readonly property var current: root.shown[root.index] ?? null

    onQueryChanged: index = 0
    onShownChanged: index = Math.max(0, Math.min(index, shown.length - 1))

    function rank(category) {
        const i = root.order.indexOf(category)
        return i < 0 ? root.order.length : i
    }

    function badge(row) {
        if (root.weatherMode !== "" && row.command === "qs ipc call weather " + root.weatherMode)
            return "yoqilgan"
        if (row.command.endsWith("theme.sh toggle"))
            return themeFile.text().trim() === "matugen" ? "Matugen" : "Midnight Slate"
        return ""
    }

    function runnable(row) {
        return !!row && row.command !== "" && row.command !== "qs ipc call shortcuts toggle"
    }

    function open() {
        const monitor = Hyprland.focusedMonitor
        const screen = monitor ? Quickshell.screens.find(s => s.name === monitor.name) : null
        if (screen)
            targetScreen = screen
        query = ""
        index = 0
        pointerAt = null
        loaded = false
        error = ""
        cascading = true
        showing = true
        themeFile.reload()
        listProc.running = false
        listProc.running = true
    }

    function close() {
        showing = false
        cascading = false
        cascadeTimer.stop()
    }

    function step(delta, wrap) {
        const n = shown.length
        if (n === 0)
            return
        index = wrap ? (index + delta + n) % n : Math.max(0, Math.min(n - 1, index + delta))
    }

    // Through Hyprland, so the command behaves exactly as when its key is pressed.
    function use() {
        if (!runnable(current))
            return
        pending = current.command
        close()
        runTimer.restart()
    }

    Timer {
        id: runTimer
        interval: 150        // screenshot tools must not catch the closing panel
        onTriggered: Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.exec_cmd(" + JSON.stringify(root.pending) + ")"])
    }

    Timer {
        id: cascadeTimer
        interval: (Theme.animCascade + Theme.animStagger * root.cascadeRows) * Theme.motionScale
        onTriggered: root.cascading = false
    }

    FileView {
        id: themeFile
        path: Quickshell.env("HOME") + "/.cache/fde/theme-mode"
        blockLoading: true
        printErrors: false
    }

    Process {
        id: listProc
        command: ["lua", root.script]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.showing)
                    return
                try {
                    const data = JSON.parse(text)
                    root.rows = data.map((r, i) => Object.assign(r, {
                        at: i,
                        search: (r.category + " " + r.text + " " + r.combos.map(c => c.join("+")).join(" ")).toLowerCase()
                    })).sort((a, b) => root.rank(a.category) - root.rank(b.category) || a.at - b.at)
                } catch (e) {
                    root.rows = []
                    root.error = "keybinds.lua o'qilmadi"
                }
                root.loaded = true
                if (root.cascading)
                    cascadeTimer.restart()
            }
        }
    }

    IpcHandler {
        target: "shortcuts"
        function toggle(): void { root.showing ? root.close() : root.open() }
        function open(): void { root.open() }
        function close(): void { root.close() }
        function status(): string {
            return JSON.stringify({ open: root.showing, total: root.rows.length, shown: root.shown.length,
                index: root.index, error: root.error })
        }
    }

    LazyLoader {
        active: root.showing

        PanelWindow {
            id: win

            readonly property real ui: (root.targetScreen?.height ?? 1080) / 1080
            function px(value) { return Math.round(value * win.ui) }

            screen: root.targetScreen
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "shortcuts"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.28)
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.close()
                }
            }

            Rectangle {
                id: card
                width: Math.min(win.px(720), win.width - win.px(48))
                height: Math.min(win.px(640), win.height - win.px(96))
                anchors.centerIn: parent
                radius: Theme.radius
                color: Theme.solid(Theme.bg, 100)
                border { width: 1; color: Theme.border }

                opacity: 0
                transform: Translate { id: rise; y: win.px(8) }
                Component.onCompleted: {
                    input.forceActiveFocus()
                    appear.start()
                }
                ParallelAnimation {
                    id: appear
                    NumberAnimation { target: card; property: "opacity"; to: 1; duration: Theme.animSnap }
                    NumberAnimation {
                        target: rise; property: "y"; to: 0
                        duration: Theme.animPop; easing.type: Easing.OutCubic
                    }
                }

                MouseArea { anchors.fill: parent }      // clicks inside do not close

                // ── Search ────────────────────────────────────────────────
                Item {
                    id: header
                    anchors { top: parent.top; left: parent.left; right: parent.right }
                    height: win.px(56)

                    Text {
                        id: searchIcon
                        anchors { left: parent.left; leftMargin: win.px(20); verticalCenter: parent.verticalCenter }
                        text: "󰍉"
                        color: Theme.textFaint
                        font { family: Theme.iconFont; pixelSize: win.px(18) }
                    }
                    TextInput {
                        id: input
                        anchors {
                            left: searchIcon.right; leftMargin: win.px(12)
                            right: counter.left; rightMargin: win.px(12)
                            verticalCenter: parent.verticalCenter
                        }
                        clip: true
                        color: Theme.text
                        selectionColor: Theme.alpha(Theme.accentSolid, 0.35)
                        selectedTextColor: Theme.text
                        font { family: root.uiFont; pixelSize: win.px(17) }
                        onTextChanged: root.query = text

                        Text {
                            anchors.fill: parent
                            visible: input.text === ""
                            text: "Tugma yoki amal qidirish"
                            color: Theme.textFaint
                            font: input.font
                        }

                        Keys.onPressed: event => {
                            const ctrl = event.modifiers & Qt.ControlModifier
                            const key = event.key
                            if (key === Qt.Key_Escape)
                                root.close()
                            else if (key === Qt.Key_Return || key === Qt.Key_Enter)
                                root.use()
                            else if (key === Qt.Key_Down || (ctrl && key === Qt.Key_J))
                                root.step(1, true)
                            else if (key === Qt.Key_Up || (ctrl && key === Qt.Key_K))
                                root.step(-1, true)
                            else if (key === Qt.Key_PageDown)
                                root.step(8, false)
                            else if (key === Qt.Key_PageUp)
                                root.step(-8, false)
                            else
                                return
                            event.accepted = true
                        }
                    }
                    Text {
                        id: counter
                        anchors { right: parent.right; rightMargin: win.px(20); verticalCenter: parent.verticalCenter }
                        text: root.loaded ? root.shown.length + " ta" : ""
                        color: Theme.textFaint
                        font { family: root.uiFont; pixelSize: win.px(12) }
                    }
                }

                Rectangle {
                    id: topRule
                    anchors { top: header.bottom; left: parent.left; right: parent.right }
                    height: 1
                    color: Theme.border
                }

                // ── Shortcuts ─────────────────────────────────────────────
                ListView {
                    id: list
                    anchors {
                        top: topRule.bottom; bottom: bottomRule.top; left: parent.left; right: parent.right
                        leftMargin: win.px(8); rightMargin: win.px(8)
                    }
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.shown
                    currentIndex: root.index
                    highlightFollowsCurrentItem: false
                    onCurrentIndexChanged: {
                        if (currentIndex === 0)
                            positionViewAtBeginning()
                        else
                            positionViewAtIndex(currentIndex, ListView.Contain)
                    }

                    delegate: Item {
                        id: entry
                        required property var modelData
                        required property int index
                        readonly property bool selected: root.index === entry.index
                        readonly property bool heads: entry.index === 0
                            || root.shown[entry.index - 1]?.category !== entry.modelData.category

                        width: list.width
                        height: (entry.heads ? win.px(32) : 0) + win.px(36)

                        transform: Translate { id: lift }
                        Component.onCompleted: {
                            if (!root.cascading)
                                return
                            entry.opacity = 0
                            lift.y = win.px(8)
                            enter.start()
                        }
                        SequentialAnimation {
                            id: enter
                            PauseAnimation {
                                duration: Theme.animStagger * Math.min(entry.index, root.cascadeRows) * Theme.motionScale
                            }
                            ParallelAnimation {
                                NumberAnimation {
                                    target: entry; property: "opacity"; to: 1
                                    duration: Theme.animCascade * Theme.motionScale
                                    easing { type: Easing.BezierSpline; bezierCurve: Theme.curveCascade }
                                }
                                NumberAnimation {
                                    target: lift; property: "y"; to: 0
                                    duration: Theme.animCascade * Theme.motionScale
                                    easing { type: Easing.BezierSpline; bezierCurve: Theme.curveCascade }
                                }
                            }
                        }

                        Text {
                            visible: entry.heads
                            anchors { left: parent.left; leftMargin: win.px(12); top: parent.top; topMargin: win.px(12) }
                            text: entry.modelData.category
                            color: Theme.accentSolid
                            font { family: root.uiFont; pixelSize: win.px(12); weight: Font.DemiBold }
                        }

                        Rectangle {
                            id: line
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                            height: win.px(36)
                            radius: win.px(8)
                            color: entry.selected ? Theme.alpha(Theme.accentSolid, 0.14) : "transparent"
                            border { width: 1; color: entry.selected ? Theme.alpha(Theme.accentSolid, 0.55) : "transparent" }

                            Text {
                                id: label
                                anchors { left: parent.left; leftMargin: win.px(12); verticalCenter: parent.verticalCenter }
                                width: Math.min(implicitWidth, line.width - keys.width - mark.width - win.px(56))
                                text: entry.modelData.text
                                elide: Text.ElideRight
                                color: Theme.text
                                font { family: root.uiFont; pixelSize: win.px(14) }
                            }
                            Text {
                                id: mark
                                anchors { left: label.right; leftMargin: win.px(10); verticalCenter: parent.verticalCenter }
                                text: root.badge(entry.modelData)
                                color: Theme.accentSolid
                                font { family: root.uiFont; pixelSize: win.px(11) }
                            }
                            Row {
                                id: keys
                                anchors { right: parent.right; rightMargin: win.px(10); verticalCenter: parent.verticalCenter }
                                spacing: win.px(8)
                                Repeater {
                                    model: entry.modelData.combos
                                    delegate: Row {
                                        id: combo
                                        required property var modelData
                                        required property int index
                                        spacing: win.px(4)
                                        Text {
                                            visible: combo.index > 0
                                            anchors.verticalCenter: parent.verticalCenter
                                            rightPadding: win.px(4)
                                            text: "yoki"
                                            color: Theme.textFaint
                                            font { family: root.uiFont; pixelSize: win.px(11) }
                                        }
                                        Repeater {
                                            model: combo.modelData
                                            delegate: Rectangle {
                                                id: cap
                                                required property string modelData
                                                width: Math.max(win.px(22), capText.implicitWidth + win.px(12))
                                                height: win.px(22)
                                                radius: win.px(5)
                                                color: Theme.bgCard
                                                border { width: 1; color: Theme.border }
                                                Text {
                                                    id: capText
                                                    anchors.centerIn: parent
                                                    text: cap.modelData
                                                    color: Theme.textDim
                                                    font { family: root.uiFont; pixelSize: win.px(11) }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: root.runnable(entry.modelData) ? Qt.PointingHandCursor : Qt.ArrowCursor
                                // Only real movement selects, not a list scrolling under a resting pointer.
                                onPositionChanged: mouse => {
                                    const now = line.mapToItem(null, mouse.x, mouse.y)
                                    const last = root.pointerAt
                                    root.pointerAt = now
                                    if (last && (Math.abs(last.x - now.x) > 0.5 || Math.abs(last.y - now.y) > 0.5))
                                        root.index = entry.index
                                }
                                onClicked: {
                                    root.index = entry.index
                                    root.use()
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: list
                    visible: root.loaded && root.shown.length === 0
                    text: root.error !== "" ? root.error : "Hech narsa topilmadi"
                    color: root.error !== "" ? Theme.danger : Theme.textFaint
                    font { family: root.uiFont; pixelSize: win.px(14) }
                }

                Rectangle {
                    id: bottomRule
                    anchors { bottom: footer.top; left: parent.left; right: parent.right }
                    height: 1
                    color: Theme.border
                }
                Item {
                    id: footer
                    anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
                    height: win.px(38)
                    Text {
                        anchors { left: parent.left; leftMargin: win.px(20); verticalCenter: parent.verticalCenter }
                        text: (root.runnable(root.current) ? "Enter yoki bosish: ishga tushirish" : "Faqat tugma bilan ishlaydi")
                            + "     ↑↓ tanlash     Esc yopish"
                        color: Theme.textFaint
                        font { family: root.uiFont; pixelSize: win.px(12) }
                    }
                }
            }
        }
    }
}
