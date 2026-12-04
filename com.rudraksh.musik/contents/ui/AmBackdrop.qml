import QtQuick

// Full-art colour field and fade for the Apple Music style, drawn by
// shaders/am_backdrop.frag. Covers the whole card; transparent above the fade.
ShaderEffect {
    id: root

    // Inputs (card coordinates)
    property real fadeStart: 0
    property real fadeEnd: 0
    property color base: "#2c2c2e"
    // Six colours: art bottom band left/centre/right, then middle band.
    property var paletteColours: []
    property bool dynamicColours: true
    // Whether the blobs drift (popup open and playing).
    property bool animating: false
    property var spectrum: null
    property bool wave: false

    // Shader uniforms
    readonly property size size: Qt.size(width, height)
    property real time: 0
    property real waveTime: 0
    property real dynamic: dynamicColours ? 1 : 0
    Behavior on dynamic {
        NumberAnimation { duration: 600; easing.type: Easing.InOutSine }
    }
    readonly property real waveAmp: wave ? width * 0.2 : 0
    property real deepen: 1 / 1.3

    function paletteAt(i) {
        return paletteColours && paletteColours.length > i ? paletteColours[i] : base
    }
    property color c0: paletteAt(0)
    property color c1: paletteAt(1)
    property color c2: paletteAt(2)
    property color c3: paletteAt(3)
    property color c4: paletteAt(4)
    property color c5: paletteAt(5)
    Behavior on c0 { ColorAnimation { duration: 700; easing.type: Easing.OutCubic } }
    Behavior on c1 { ColorAnimation { duration: 700; easing.type: Easing.OutCubic } }
    Behavior on c2 { ColorAnimation { duration: 700; easing.type: Easing.OutCubic } }
    Behavior on c3 { ColorAnimation { duration: 700; easing.type: Easing.OutCubic } }
    Behavior on c4 { ColorAnimation { duration: 700; easing.type: Easing.OutCubic } }
    Behavior on c5 { ColorAnimation { duration: 700; easing.type: Easing.OutCubic } }

    readonly property vector4d s0: spectrum ? spectrum.s0 : Qt.vector4d(0, 0, 0, 0)
    readonly property vector4d s1: spectrum ? spectrum.s1 : Qt.vector4d(0, 0, 0, 0)
    readonly property vector4d s2: spectrum ? spectrum.s2 : Qt.vector4d(0, 0, 0, 0)
    readonly property vector4d s3: spectrum ? spectrum.s3 : Qt.vector4d(0, 0, 0, 0)

    fragmentShader: Qt.resolvedUrl("shaders/am_backdrop.frag.qsb")
    blending: true

    FrameAnimation {
        running: root.visible && (root.animating && root.dynamic > 0
                                  || (root.wave && root.spectrum && root.spectrum.moving))
        onTriggered: {
            const dt = Math.min(0.05, frameTime)
            if (root.animating)
                root.time += dt
            root.waveTime += dt
        }
    }
}
