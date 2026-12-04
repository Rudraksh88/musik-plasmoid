import QtQuick
import QtWebSockets
import org.kde.plasma.plasma5support as P5Support

// Live music spectrum for the Apple Music style, read from the same Python
// backend as the classic visualizer (same port and bar count, so either can
// start it and both can share it). Exposes 16 smoothed levels, 0..1, packed
// four per vector for the backdrop shader.
Item {
    id: root

    property bool active: false
    property int backendPort: 13769
    // Must match MusicVisualizer.barCount: the backend is launched once with
    // a fixed --bars and frames of another length are rejected.
    property int barCount: 48

    // The player whose audio to capture (MPRIS process id + names); the
    // backend records only that player's PipeWire stream.
    property int targetPid: 0
    property var targetNames: []
    onTargetPidChanged: pushTarget()
    onTargetNamesChanged: pushTarget()
    function pushTarget() {
        if (socket.status !== WebSocket.Open)
            return
        socket.sendTextMessage(JSON.stringify({
            target: targetPid || (targetNames && targetNames.length)
                ? { pid: targetPid, names: targetNames } : null
        }))
    }

    readonly property bool live: socket.status === WebSocket.Open && hasData
    property bool hasData: false

    readonly property vector4d s0: Qt.vector4d(_levels[0], _levels[1], _levels[2], _levels[3])
    readonly property vector4d s1: Qt.vector4d(_levels[4], _levels[5], _levels[6], _levels[7])
    readonly property vector4d s2: Qt.vector4d(_levels[8], _levels[9], _levels[10], _levels[11])
    readonly property vector4d s3: Qt.vector4d(_levels[12], _levels[13], _levels[14], _levels[15])
    // True while there is still motion to draw (playing, or decaying to rest).
    readonly property bool moving: active || _energy > 0.002

    property var _levels: new Array(16).fill(0)
    property var _targets: new Array(16).fill(0)
    property real _energy: 0

    P5Support.DataSource {
        id: launcher
        engine: "executable"
        onNewData: (sourceName) => disconnectSource(sourceName)

        function launch() {
            const script = Qt.resolvedUrl("../scripts/visualizer_backend.py")
                             .toString().replace(/^file:\/\//, "")
            connectSource("setsid python3 '" + script + "' --port " + root.backendPort
                          + " --bars " + root.barCount + " >/dev/null 2>&1 &")
        }
    }

    WebSocket {
        id: socket
        url: "ws://127.0.0.1:" + root.backendPort
        active: root.active

        onTextMessageReceived: (message) => {
            let bars
            try {
                bars = JSON.parse(message)
            } catch (error) {
                return
            }
            if (!Array.isArray(bars) || bars.length === 0)
                return
            const group = bars.length / 16
            const next = new Array(16)
            for (let i = 0; i < 16; ++i) {
                const from = Math.floor(i * group)
                const to = Math.max(from + 1, Math.floor((i + 1) * group))
                let sum = 0
                for (let j = from; j < to; ++j)
                    sum += Number(bars[j]) || 0
                next[i] = sum / (to - from)
            }
            root._targets = next
            root.hasData = true
        }
        onStatusChanged: {
            if (socket.status === WebSocket.Open)
                root.pushTarget()
            else
                root.hasData = false
        }
    }

    // While wanted but not connected: (re)spawn the backend and retry.
    Timer {
        interval: 3000
        repeat: true
        running: root.active && socket.status !== WebSocket.Open
        triggeredOnStart: true
        onTriggered: {
            launcher.launch()
            socket.active = false
            socket.active = Qt.binding(() => root.active)
        }
    }

    onActiveChanged: if (!active) _targets = new Array(16).fill(0)

    // Per-frame smoothing: quick attack, slower release.
    FrameAnimation {
        running: root.moving
        onTriggered: {
            const dt = Math.min(0.05, frameTime)
            const up = 1 - Math.exp(-dt * 22)
            const down = 1 - Math.exp(-dt * 7)
            const next = new Array(16)
            let energy = 0
            for (let i = 0; i < 16; ++i) {
                const current = root._levels[i]
                const target = root.active ? root._targets[i] : 0
                next[i] = current + (target - current) * (target > current ? up : down)
                energy += next[i]
            }
            root._levels = next
            root._energy = energy / 16
        }
    }
}
