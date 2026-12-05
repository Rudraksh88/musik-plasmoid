import QtQuick

// The glass surface edge, drawn over full-bleed content that covers the one
// Plasma paints behind it. Ported from macdialog's Plate.qml:
//   - a dark 1 px outline, full strength down the sides and easing to
//     `outlineCenterStrength` of it across the top and bottom;
//   - the bell light: top and bottom light swelling to mid-edge in a bell, a
//     rim down the sides fading out by mid-height, and an exponential glow
//     under it, added plus-lighter.
// Both come from one shader (shaders/am_glassedge.frag) solved on the same
// cubic corner, so the line and the light are always concentric. (Plate.qml
// strokes its outline with a Shape; Shape strokes don't render in
// plasmashell.) The item is the surface rect: the outline runs from its edge
// inwards.
ShaderEffect {
    id: root

    property real radius: 16
    property real handle: 0.757
    property bool light: true

    // Plate.qml defaults (the dock Grid's glass values x rimIntensity).
    // Full strength here (Plate.qml uses 0.65): over album art the light
    // read too faint.
    property real rimIntensity: 1.0
    property real rimDepthPx: 1.0
    property real rimLightLevel: 0.328
    property real glowDepthPx: 30.7
    property real glowLightLevel: 0.05
    property color outline: Qt.rgba(0, 0, 0, 0.38)
    property real outlineCenterStrength: 0.45
    property real outlineCornerReach: 0.3
    // Top and bottom light where the corners begin, and at mid-edge. The
    // dock's 0.70 / 1 reads as a flat line here; this shows the bell.
    property real bellEnds: 0.45
    property real bellPeak: 1.15
    // The light takes the hue of what it sits on (0: plain white light).
    // tintSource: a small, mipmapped copy of the content under this rect.
    property var tintSource
    property real vibrancy: 0.75
    property real tintSaturation: 1.3

    // Shader uniforms
    readonly property size itemSize: Qt.size(width, height)
    readonly property real cornerRadius: Math.max(0, Math.min(radius, width / 2, height / 2))
    readonly property real handleFactor: handle
    readonly property real outlineWidth: 1.0
    // The light starts at the outline's inner edge.
    readonly property real innerEdge: outlineWidth
    readonly property real rimDepth: rimDepthPx
    readonly property real rimLight: light ? rimLightLevel * rimIntensity : 0
    readonly property real glowDepth: glowDepthPx
    readonly property real glowLight: light ? glowLightLevel * rimIntensity : 0
    readonly property real additive: 1
    readonly property color outlineColor: outline
    readonly property real outlineCenter: outlineCenterStrength
    // Where the side strength has eased to the centre's, as a fraction of the
    // width (clamped as the dock's plate rules clamp it).
    readonly property real outlineSideStop: Math.max(0.005, Math.min(0.25,
        (radius * outlineCornerReach + 1) / Math.max(width, 1)))

    blending: true
    fragmentShader: Qt.resolvedUrl("shaders/am_glassedge.frag.qsb")
}
