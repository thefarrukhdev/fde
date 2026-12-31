pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

// Clipboard history panel (Super+V). Data and actions live in hypr/scripts/clipboard.py;
// the window exists only while it is open.
Scope {
    id: root

    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/scripts/clipboard.py"
    readonly property string uiFont: "Fira Sans"

    property bool showing: false
    property var targetScreen: Quickshell.screens[0]
    property var items: []
    property bool loaded: false
    property string error: ""
    property string query: ""
    property int filter: 0
    property int index: 0
    property bool revealed: false     // secret entry shown in clear
    property var detail: null         // full text of the selected entry
    property bool wipeArmed: false
    property var pointerAt: null      // last mouse position, to tell movement from mapping
    // True only while the panel is opening: rows created later (scroll, search, pin) just appear.
    property bool cascading: false
    readonly property int cascadeRows: 12      // later rows share the last delay

    readonly property var filters: [
        { id: "all",    label: "Hammasi" },
        { id: "text",   label: "Matn" },
        { id: "link",   label: "Havola" },
        { id: "image",  label: "Rasm" },
        { id: "color",  label: "Rang" },
        { id: "pinned", label: "Qadalgan" }
    ]
    readonly property var shown: {
        const f = root.filters[root.filter].id
        const q = root.query.trim().toLowerCase()
        return root.items.filter(i => (f === "all" || (f === "pinned" ? i.pinned : i.kind === f))
                                      && (q === "" || i.search.indexOf(q) !== -1))
    }
    readonly property var current: root.shown[root.index] ?? null
    readonly property string currentKey: root.current ? root.current.key : ""

    onQueryChanged: index = 0
    onFilterChanged: index = 0
    onShownChanged: index = Math.max(0, Math.min(index, shown.length - 1))
    onCurrentKeyChanged: {
        revealed = false
        detail = null
        if (currentKey !== "")
            detailTimer.restart()
    }

    function glyph(kind) {
        return { text: "󰦨", link: "󰌹", image: "󰋩", color: "󰏘", binary: "󰈔" }[kind] ?? "󰦨"
    }

    function open() {
        const monitor = Hyprland.focusedMonitor
        const screen = monitor ? Quickshell.screens.find(s => s.name === monitor.name) : null
        if (screen)
            targetScreen = screen
        query = ""
        filter = 0
        index = 0
        wipeArmed = false
        pointerAt = null
        loaded = false
        cascading = true
        showing = true
        reload()
    }

    function close() {
        showing = false
        cascading = false
        cascadeTimer.stop()
        items = []          // nothing from the clipboard stays in memory
        detail = null
        error = ""
    }

    function reload() {
        listProc.running = false
        listProc.running = true
    }

    function step(delta, wrap) {
        const n = shown.length
        if (n === 0)
            return
        index = wrap ? (index + delta + n) % n : Math.max(0, Math.min(n - 1, index + delta))
    }

    function cycleFilter(delta) {
        filter = (filter + delta + filters.length) % filters.length
    }

    // Close first, so that focus is back on the window we paste into.
    function use(paste) {
        if (!current)
            return
        const command = [script, "use", current.key]
        if (paste)
            command.push("--paste")
        close()
        Quickshell.execDetached(command)
    }

    function openLink() {
        if (!current || current.kind !== "link")
            return
        const key = current.key
        close()
        Quickshell.execDetached([script, "open", key])
    }

    function act(verb) {
        if (actionProc.running || (verb !== "wipe" && !current))
            return
        actionProc.command = verb === "wipe" ? [script, verb] : [script, verb, current.key]
        actionProc.running = true
    }

    function wipe() {
        if (wipeArmed) {
            wipeArmed = false
            act("wipe")
        } else {
            wipeArmed = true
            wipeTimer.restart()
        }
    }

    Timer {
        id: cascadeTimer
        interval: (Theme.animCascade + Theme.animStagger * root.cascadeRows) * Theme.motionScale
        onTriggered: root.cascading = false
    }

    Timer {
        id: wipeTimer
        interval: 3000
        onTriggered: root.wipeArmed = false
    }

    Timer {
        id: detailTimer
        interval: 40
        onTriggered: {
            if (!root.current || root.current.kind === "image")
                return
            if (showProc.running) {
                restart()
                return
            }
            showProc.command = [root.script, "show", root.current.key]
            showProc.running = true
        }
    }

    Process {
        id: listProc
        command: [root.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.showing)
                    return
                try {
                    const data = JSON.parse(text)
                    root.items = data.items.map(i => Object.assign(i, {
                        search: (i.preview + " " + i.detail).toLowerCase()
                    }))
                    root.error = data.error
                } catch (e) {
                    root.items = []
                    root.error = "clipboard.py javobi o'qilmadi"
                }
                root.loaded = true
                if (root.cascading)
                    cascadeTimer.restart()
            }
        }
    }

    Process {
        id: showProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    if (root.current && data.key === root.current.key)
                        root.detail = data
                } catch (e) {
                    root.detail = null      // the entry vanished; the row preview stays
                }
            }
        }
    }

    Process {
        id: actionProc
        onExited: if (root.showing) root.reload()
    }

    IpcHandler {
        target: "clipboard"
        function toggle(): void { root.showing ? root.close() : root.open() }
        function open(): void { root.open() }
        function close(): void { root.close() }
        function status(): string {
            return JSON.stringify({
                open: root.showing,
                filter: root.filters[root.filter].id,
                index: root.index,
                shown: root.shown.length,
                total: root.items.length,
                kind: root.current ? root.current.kind : "",
                secret: root.current ? root.current.secret : false,
                revealed: root.revealed
            })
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
            WlrLayershell.namespace: "clipboard"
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
                width: Math.min(win.px(880), win.width - win.px(48))
                height: Math.min(win.px(560), win.height - win.px(96))
                anchors.centerIn: parent
                radius: Theme.radius
                color: Theme.solid(Theme.bg, 100)     // nothing behind may shine through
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
                            text: "Clipboard tarixidan qidirish"
                            color: Theme.textFaint
                            font: input.font
                        }

                        Keys.onPressed: event => {
                            const ctrl = event.modifiers & Qt.ControlModifier
                            const shift = event.modifiers & Qt.ShiftModifier
                            const alt = event.modifiers & Qt.AltModifier
                            const key = event.key

                            if (key === Qt.Key_Escape)
                                root.close()
                            else if (key === Qt.Key_Return || key === Qt.Key_Enter)
                                root.use(!shift)
                            else if (key === Qt.Key_Down || (ctrl && key === Qt.Key_J))
                                root.step(1, true)
                            else if (key === Qt.Key_Up || (ctrl && key === Qt.Key_K))
                                root.step(-1, true)
                            else if (key === Qt.Key_PageDown)
                                root.step(7, false)
                            else if (key === Qt.Key_PageUp)
                                root.step(-7, false)
                            else if (key === Qt.Key_Tab)
                                root.cycleFilter(1)
                            else if (key === Qt.Key_Backtab)
                                root.cycleFilter(-1)
                            else if (ctrl && key >= Qt.Key_1 && key <= Qt.Key_6)
                                root.filter = key - Qt.Key_1
                            else if (ctrl && shift && key === Qt.Key_Delete)
                                root.wipe()
                            // Delete edits the query unless there is nothing left to delete there.
                            else if (key === Qt.Key_Delete
                                     && (alt || (input.selectedText === "" && input.cursorPosition === input.length)))
                                root.act("delete")
                            else if (ctrl && key === Qt.Key_P)
                                root.act("pin")
                            else if (ctrl && key === Qt.Key_O)
                                root.openLink()
                            else if (ctrl && key === Qt.Key_R)
                                root.revealed = !root.revealed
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
                        font { family: root.uiFont; pixelSize: win.px(13) }
                    }
                }

                // ── Filters ───────────────────────────────────────────────
                Row {
                    id: chips
                    anchors { top: header.bottom; left: parent.left; leftMargin: win.px(16) }
                    spacing: win.px(6)
                    Repeater {
                        model: root.filters
                        Rectangle {
                            id: chip
                            required property var modelData
                            required property int index
                            readonly property bool active: root.filter === chip.index
                            width: chipLabel.implicitWidth + win.px(22)
                            height: win.px(28)
                            radius: win.px(8)
                            color: chip.active ? Theme.alpha(Theme.accentSolid, 0.16) : "transparent"
                            border { width: 1; color: chip.active ? Theme.accentSolid : Theme.border }
                            Text {
                                id: chipLabel
                                anchors.centerIn: parent
                                text: chip.modelData.label
                                color: chip.active ? Theme.text : Theme.textDim
                                font { family: root.uiFont; pixelSize: win.px(13) }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.filter = chip.index
                            }
                        }
                    }
                }

                Rectangle {
                    id: topRule
                    anchors { top: chips.bottom; topMargin: win.px(12); left: parent.left; right: parent.right }
                    height: 1
                    color: Theme.border
                }

                // ── List ──────────────────────────────────────────────────
                ListView {
                    id: list
                    anchors {
                        top: topRule.bottom; bottom: bottomRule.top; left: parent.left
                        margins: win.px(8)
                    }
                    width: Math.round(card.width * 0.47)
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    spacing: win.px(2)
                    model: root.shown
                    currentIndex: root.index
                    highlightFollowsCurrentItem: false
                    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool selected: root.index === row.index
                        readonly property bool masked: row.modelData.secret && !(row.selected && root.revealed)

                        width: list.width
                        height: win.px(52)
                        radius: win.px(8)
                        color: row.selected ? Theme.alpha(Theme.accentSolid, 0.14) : "transparent"
                        border { width: 1; color: row.selected ? Theme.alpha(Theme.accentSolid, 0.55) : "transparent" }

                        transform: Translate { id: lift }
                        Component.onCompleted: {
                            if (!root.cascading)
                                return
                            row.opacity = 0
                            lift.y = win.px(8)
                            enter.start()
                        }
                        SequentialAnimation {
                            id: enter
                            PauseAnimation {
                                duration: Theme.animStagger * Math.min(row.index, root.cascadeRows) * Theme.motionScale
                            }
                            ParallelAnimation {
                                NumberAnimation {
                                    target: row; property: "opacity"; to: 1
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

                        Rectangle {
                            id: tile
                            anchors { left: parent.left; leftMargin: win.px(8); verticalCenter: parent.verticalCenter }
                            width: win.px(36)
                            height: win.px(36)
                            radius: win.px(6)
                            clip: true
                            color: row.modelData.swatch !== "" ? row.modelData.swatch : Theme.bgCard
                            border { width: 1; color: Theme.border }
                            Image {
                                anchors { fill: parent; margins: 1 }
                                visible: row.modelData.image !== ""
                                source: row.modelData.image !== "" ? "file://" + row.modelData.image : ""
                                sourceSize { width: win.px(108) }
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: false
                            }
                            Text {
                                anchors.centerIn: parent
                                visible: row.modelData.image === "" && row.modelData.swatch === ""
                                text: row.modelData.secret ? "󰌾" : root.glyph(row.modelData.kind)
                                color: Theme.textDim
                                font { family: Theme.iconFont; pixelSize: win.px(16) }
                            }
                        }
                        Column {
                            anchors {
                                left: tile.right; leftMargin: win.px(10)
                                right: pinMark.left; rightMargin: win.px(6)
                                verticalCenter: parent.verticalCenter
                            }
                            spacing: win.px(2)
                            Text {
                                width: parent.width
                                text: row.masked ? "••••••••••" : row.modelData.preview
                                textFormat: Text.PlainText      // clipboard text is never markup
                                maximumLineCount: 1
                                elide: Text.ElideRight
                                color: Theme.text
                                font { family: root.uiFont; pixelSize: win.px(14) }
                            }
                            Text {
                                width: parent.width
                                visible: text !== ""
                                text: row.modelData.secret ? "Maxfiy ko'rinadi" : row.modelData.detail
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: Theme.textFaint
                                font { family: root.uiFont; pixelSize: win.px(11) }
                            }
                        }
                        Text {
                            id: pinMark
                            anchors { right: parent.right; rightMargin: win.px(10); verticalCenter: parent.verticalCenter }
                            width: row.modelData.pinned ? implicitWidth : 0
                            visible: row.modelData.pinned
                            text: "󰐃"
                            color: Theme.accentSolid
                            font { family: Theme.iconFont; pixelSize: win.px(14) }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            // Only real movement selects: a list opening or scrolling under
                            // a resting pointer must not.
                            onPositionChanged: mouse => {
                                const now = row.mapToItem(null, mouse.x, mouse.y)
                                const last = root.pointerAt
                                root.pointerAt = now
                                if (last && (Math.abs(last.x - now.x) > 0.5 || Math.abs(last.y - now.y) > 0.5))
                                    root.index = row.index
                            }
                            onClicked: mouse => {
                                root.index = row.index
                                root.use(mouse.button === Qt.LeftButton)
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: list
                    width: list.width - win.px(32)
                    visible: root.loaded && root.shown.length === 0
                    text: root.error !== "" ? root.error
                        : root.items.length === 0 ? "Clipboard bo'sh" : "Hech narsa topilmadi"
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: root.error !== "" ? Theme.danger : Theme.textFaint
                    font { family: root.uiFont; pixelSize: win.px(14) }
                }

                Rectangle {
                    id: split
                    anchors { top: topRule.bottom; bottom: bottomRule.top; left: list.right; leftMargin: win.px(8) }
                    width: 1
                    color: Theme.border
                }

                // ── Preview ───────────────────────────────────────────────
                Item {
                    id: pane
                    anchors {
                        top: topRule.bottom; bottom: bottomRule.top
                        left: split.right; right: parent.right
                        margins: win.px(16)
                    }
                    readonly property var entry: root.current
                    readonly property bool masked: !!entry && entry.secret && !root.revealed
                    readonly property string body: !entry ? ""
                        : masked ? "••••••••••••\n\nCtrl+R: ko'rsatish"
                        : root.detail ? root.detail.text + (root.detail.truncated ? "\n…" : "")
                        : entry.preview

                    Image {
                        anchors { fill: parent; bottomMargin: win.px(24) }
                        visible: !!pane.entry && pane.entry.image !== ""
                        source: visible ? "file://" + pane.entry.image : ""
                        sourceSize { width: win.px(900) }
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        cache: false
                    }

                    Rectangle {
                        id: colorBlock
                        anchors { top: parent.top; left: parent.left; right: parent.right }
                        height: win.px(150)
                        radius: win.px(8)
                        visible: !!pane.entry && pane.entry.swatch !== ""
                        color: visible ? pane.entry.swatch : "transparent"
                        border { width: 1; color: Theme.border }
                    }

                    Flickable {
                        anchors {
                            top: colorBlock.visible ? colorBlock.bottom : parent.top
                            topMargin: colorBlock.visible ? win.px(12) : 0
                            left: parent.left; right: parent.right
                            bottom: parent.bottom; bottomMargin: win.px(24)
                        }
                        visible: !!pane.entry && pane.entry.kind !== "image"
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        contentHeight: bodyText.implicitHeight
                        Text {
                            id: bodyText
                            width: parent.width
                            text: pane.body
                            textFormat: Text.PlainText
                            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                            color: Theme.textDim
                            font { family: Theme.fontFamily; pixelSize: win.px(12) }
                        }
                    }

                    Text {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: !pane.entry ? ""
                            : pane.entry.kind === "image" ? pane.entry.detail
                            : root.detail ? root.detail.chars + " belgi · " + root.detail.lines + " qator" : ""
                        color: Theme.textFaint
                        font { family: root.uiFont; pixelSize: win.px(11) }
                    }
                }

                // ── Key hints ─────────────────────────────────────────────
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
                        text: root.wipeArmed
                            ? "Yana Ctrl+Shift+Del: tarix butunlay o'chadi (qadalganlar qoladi)"
                            : ["Enter qo'yish", "Shift+Enter nusxalash", "Ctrl+P qadash", "Del o'chirish",
                               root.current && root.current.kind === "link" ? "Ctrl+O ochish" : "",
                               root.current && root.current.secret
                                   ? (root.revealed ? "Ctrl+R yashirish" : "Ctrl+R ko'rsatish") : "",
                               "Tab filtr"].filter(s => s !== "").join("    ")
                        color: root.wipeArmed ? Theme.danger : Theme.textFaint
                        font { family: root.uiFont; pixelSize: win.px(12) }
                    }
                }
            }
        }
    }
}
