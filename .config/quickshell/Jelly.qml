import QtQuick

// Damped spring squash-and-stretch ("jelly" / water-droplet settle);
// call kick(amp) or kickAfter(amp, ms) to wobble horizontally & vertically.
Scale {
    id: jelly

    property Item target: null
    property real anchorX: 0.5
    property real anchorY: 0.5
    property real spread: jelly.naturalSpread
    readonly property real naturalSpread: (jelly.target && jelly.target.width > 0 && jelly.target.height >= 0)
        ? Math.max(0.2, Math.min(0.85, 2.0 * jelly.target.height / jelly.target.width))
        : 0.7
    property real frequency: 4.2
    property real damping: 0.22
    property real timeScale: Theme.motionScale
    property real gain: Theme.jelly
    property real stretch: 0
    property real _v: 0
    property real _delayAmp: 0
    readonly property bool wobbling: jelly._run.running || jelly._delay.running

    function kick(amp) {
        if (!jelly.target || jelly.gain <= 0 || jelly.timeScale <= 0)
            return
        const w = 2 * Math.PI * jelly.frequency
        if (!(w > 0))
            return
        const a = Math.max(-0.25, Math.min(0.25, amp * jelly.gain))
        if (!Number.isFinite(a) || a === 0)
            return
        if (Math.abs(a) < 0.0003 && Math.abs(jelly.stretch) < 0.0003 && Math.abs(jelly._v) < 0.006 * w)
            return

        const x = jelly.stretch
        const before = Math.sqrt(x * x + (jelly._v / w) * (jelly._v / w))
        let v = jelly._v + a * w
        const most = Math.max(before, Math.abs(a))
        if (Math.sqrt(x * x + (v / w) * (v / w)) > most) {
            const keep = Math.sqrt(Math.max(0, most * most - x * x)) * w
            v = v >= 0 ? keep : -keep
        }
        jelly._v = v
        jelly._run.running = true
    }

    function kickAfter(amp, ms) {
        if (!jelly.target || jelly.gain <= 0 || jelly.timeScale <= 0)
            return

        if (ms <= 0) {
            jelly._delay.stop()
            jelly.kick(amp)
            return
        }
        jelly._delayAmp = amp
        jelly._delay.interval = ms
        jelly._delay.restart()
    }

    function rest() {
        jelly._delay.stop()
        jelly._run.running = false
        jelly._v = 0
        jelly.stretch = 0
    }

    onGainChanged: {
        if (jelly.gain <= 0)
            jelly.rest()
    }

    onTimeScaleChanged: {
        if (jelly.timeScale <= 0)
            jelly.rest()
    }

    onTargetChanged: {
        if (!jelly.target)
            jelly.rest()
    }

    Component.onDestruction: jelly.rest()

    origin.x: jelly.target ? jelly.target.width * jelly.anchorX : 0
    origin.y: jelly.target ? jelly.target.height * jelly.anchorY : 0
    xScale: 1 - jelly.stretch * jelly.spread
    yScale: 1 + jelly.stretch

    property Timer _delay: Timer {
        onTriggered: jelly.kick(jelly._delayAmp)
    }

    property FrameAnimation _run: FrameAnimation {
        onTriggered: {
            const w = 2 * Math.PI * jelly.frequency
            if (!jelly.target || jelly.gain <= 0 || jelly.timeScale <= 0 || !(w > 0)) {
                jelly.rest()
                return
            }
            const c = 2 * Math.max(0.02, jelly.damping) * w
            const ft = Number.isFinite(frameTime) ? Math.max(0, Math.min(0.05, frameTime)) : 0
            const dt = ft / Math.max(0.05, jelly.timeScale)
            const steps = Math.max(1, Math.ceil(dt / 0.004))
            const h = dt / steps
            let x = jelly.stretch
            let v = jelly._v
            for (let i = 0; i < steps; i++) {
                v += (-w * w * x - c * v) * h
                x += v * h
            }
            if (Math.abs(x) < 0.0003 && Math.abs(v) < 0.006 * w) {
                x = 0
                v = 0
                jelly._run.running = false
            }
            jelly._v = v
            jelly.stretch = x
        }
    }
}
