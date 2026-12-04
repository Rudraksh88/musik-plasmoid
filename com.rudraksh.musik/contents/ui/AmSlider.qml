import QtQuick

// Apple Music style track slider (song progress and volume): no knob, a filled
// primary-vibrancy segment over a dim secondary-vibrancy rail.
//
// Motion
//   - Hover/press thickens the rail on a spring, so it settles with a small
//     overshoot instead of easing linearly.
//   - Elastic limits, ported from mpv modernz's qt_bounce: pushing past an end
//     (dragging beyond it, or a wheel/button step that is already at the limit)
//     stretches the rail toward that end and thins it; letting go returns it
//     with a damped cosine, so it rebounds once before resting.
//
// The vibrancy layers keep a fixed size and only the shapes inside them move.
// Resizing a layer texture every animation frame made the growth shimmer.
Item {
    id: root

    // Externally driven value, 0..1.
    property real value: 0
    property bool interactive: true
    property real thickness: 6
    property real activeThickness: 10
    // Inactive rail strength relative to the secondary vibrancy recipe.
    property real railEmphasis: 0.3
    // Glide between external updates (position polling arrives every 200 ms).
    property bool smoothFollow: true

    // Elastic limit feedback (mpv: qt_*_osd_bounce_*).
    property real stretchDistance: 8     // px the rail stretches past a limit
    property real squeezeScale: 0.88     // thinnest cross-section at full stretch
    property int attackDuration: 80      // ms to reach full tension
    property int bounceDuration: 360     // ms for attack + elastic return

    readonly property bool pressed: mouseArea.pressed
    readonly property bool hovered: mouseArea.containsMouse
    // While dragging, and briefly after release until `value` catches up, the
    // slider shows the dragged value instead of the stale external one.
    readonly property bool showingDrag: pressed || holding
    readonly property real visualValue: clamp(showingDrag ? dragValue : animatedValue)

    property real dragValue: 0
    property bool holding: false
    // Driven explicitly (not a Behavior on a binding): while the drag value is
    // shown, every external update snaps straight in underneath it, so when
    // the drag view ends there is nothing stale left to animate from. A
    // Behavior here re-enabled itself mid-update (onValueChanged cleared
    // `holding` first), flashing the old position for a frame and replaying
    // the move from there.
    property real animatedValue: 0
    Component.onCompleted: animatedValue = value

    NumberAnimation {
        id: follow
        target: root
        property: "animatedValue"
        duration: 220
        easing.type: Easing.Linear
    }

    function followTo(target) {
        if (!smoothFollow) {
            follow.stop()
            animatedValue = target
            return
        }
        follow.stop()
        follow.from = animatedValue
        follow.to = target
        follow.start()
    }

    // Live while dragging.
    signal moved(real value)
    // Once on release.
    signal committed(real value)
    // Mouse wheel, in notches (positive = up). Not emitted for a step that is
    // already blocked by the limit; that one bounces instead.
    signal wheelStep(real steps)

    function clamp(v) {
        return Math.max(0, Math.min(1, v || 0))
    }

    implicitHeight: activeThickness * 2

    onValueChanged: {
        if (showingDrag) {
            follow.stop()
            animatedValue = value
            if (holding && Math.abs(value - dragValue) < 0.02)
                holding = false
        } else {
            followTo(value)
        }
    }

    // The player never confirmed the dragged value (seek refused, or a slow
    // reply): glide on from it to wherever the player is, rather than jump.
    Timer {
        id: holdTimer
        interval: 900
        onTriggered: {
            if (!root.holding)
                return
            root.animatedValue = root.dragValue
            root.holding = false
            root.followTo(root.value)
        }
    }

    // ---- Hover growth on a spring
    property real grow: root.interactive && (root.pressed || root.hovered) ? 1 : 0
    Behavior on grow {
        SpringAnimation { spring: 5; damping: 0.28; epsilon: 0.002 }
    }
    readonly property real railThickness: thickness + (activeThickness - thickness) * grow

    // ---- Elastic limit tension
    // Signed: > 0 stretched toward `tensionDirection`, < 0 the rebound.
    property real tension: 0
    property int tensionDirection: 1
    property real _releaseFrom: 0
    property real _releaseProgress: 0

    // Diminishing-returns stretch for a drag that overshoots by `px`.
    function rubber(px) {
        return 1 - Math.exp(-px / (stretchDistance * 3))
    }

    // Input rejected at a limit (+1 = past the end, -1 = before the start).
    function bounce(direction) {
        releaseAnim.stop()
        if (direction !== tensionDirection && tension > 0)
            tension = 0
        tensionDirection = direction >= 0 ? 1 : -1
        pulseAnim.restart()
    }

    function releaseTension() {
        pulseAnim.stop()
        if (Math.abs(tension) < 0.001) {
            tension = 0
            return
        }
        _releaseFrom = tension
        releaseAnim.restart()
    }

    SequentialAnimation {
        id: pulseAnim
        NumberAnimation {
            target: root
            property: "tension"
            to: 1
            duration: root.attackDuration
            easing.type: Easing.OutCubic
        }
        ScriptAction { script: root.releaseTension() }
    }

    NumberAnimation {
        id: releaseAnim
        target: root
        property: "_releaseProgress"
        from: 0
        to: 1
        duration: Math.max(1, root.bounceDuration - root.attackDuration)
        onFinished: root.tension = 0
    }
    on_ReleaseProgressChanged: {
        if (releaseAnim.running) {
            const p = _releaseProgress
            tension = _releaseFrom * Math.exp(-5 * p) * Math.cos(2 * Math.PI * p)
        }
    }

    // ---- Geometry (root coordinates)
    readonly property real stretchPx: stretchDistance * tension
    readonly property real trackWidth: Math.max(0, width + stretchPx)
    readonly property real trackX: tensionDirection < 0 ? -stretchPx : 0
    readonly property real trackHeight: railThickness * (1 - (1 - squeezeScale) * tension)
    readonly property real trackY: (height - trackHeight) / 2
    readonly property real fillWidth: trackWidth * visualValue

    // Layers are padded so the stretch never reaches their edges.
    readonly property real layerMargin: Math.ceil(stretchDistance + 2)
    // Rounded so the split between fill and rail sits on a pixel. An empty
    // fill doesn't split at all: rounding the bare track start (fractional
    // while the rail stretches or rebounds) exposed up to half a pixel of the
    // fill's rounded end as a dot.
    readonly property real fillEdge: fillWidth > 0 ? Math.round(layerMargin + trackX + fillWidth) : 0

    // Remaining (inactive) part of the rail.
    AmVibrant {
        id: railLayer
        x: -root.layerMargin
        width: root.width + 2 * root.layerMargin
        height: root.height
        level: "secondary"
        emphasis: root.railEmphasis

        Item {
            x: root.fillEdge
            width: Math.max(0, parent.width - root.fillEdge)
            height: parent.height
            clip: true

            Rectangle {
                x: root.layerMargin + root.trackX - parent.x
                y: root.trackY
                width: root.trackWidth
                height: root.trackHeight
                radius: height / 2
                color: railLayer.ink
                antialiasing: true
            }
        }
    }

    // Filled part.
    AmVibrant {
        id: fillLayer
        x: -root.layerMargin
        width: root.width + 2 * root.layerMargin
        height: root.height
        level: "primary"

        Item {
            width: Math.max(0, root.fillEdge)
            height: parent.height
            clip: true

            Rectangle {
                x: root.layerMargin + root.trackX
                y: root.trackY
                width: root.trackWidth
                height: root.trackHeight
                radius: height / 2
                color: fillLayer.ink
                antialiasing: true
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive
        preventStealing: true

        function track(x) {
            root.dragValue = root.clamp(x / Math.max(1, width))
            const over = x < 0 ? -x : (x > width ? x - width : 0)
            if (over > 0) {
                pulseAnim.stop()
                releaseAnim.stop()
                root.tensionDirection = x < 0 ? -1 : 1
                root.tension = root.rubber(over)
            } else if (!pulseAnim.running && !releaseAnim.running) {
                root.tension = 0
            }
            root.moved(root.dragValue)
        }

        onPressed: (mouse) => {
            holdTimer.stop()
            root.holding = false
            track(mouse.x)
        }
        onPositionChanged: (mouse) => {
            if (pressed)
                track(mouse.x)
        }
        onReleased: {
            root.holding = true
            holdTimer.restart()
            if (root.tension > 0)
                root.releaseTension()
            root.committed(root.dragValue)
        }
        onWheel: (wheel) => {
            const steps = wheel.angleDelta.y / 120
            if (steps > 0 && root.value >= 0.999)
                root.bounce(1)
            else if (steps < 0 && root.value <= 0.001)
                root.bounce(-1)
            else if (steps !== 0)
                root.wheelStep(steps)
        }
    }
}
