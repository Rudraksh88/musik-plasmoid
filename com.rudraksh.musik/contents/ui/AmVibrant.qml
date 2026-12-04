import QtQuick
import QtQuick.Effects
import QtQuick.Window

// Apple Music style vibrancy for any content (text, shapes, icons).
//
// There is no native plus-lighter blend in Qt Quick, so this fakes it the same
// way the full-player song title and MacWhiteLabel do: draw the content white
// (or nearly transparent white), cache it in a layer, then push it through a
// MultiEffect whose brightness/contrast lift the premultiplied colour above its
// alpha. The result composites as mostly additive light that keeps a hint of
// whatever sits underneath.
//
//   level: "primary"   -> song-title recipe (white, 0.44 opacity, b 0.8 / c 0.07)
//   level: "secondary" -> MacWhiteLabel "sub" recipe (#08FFFFFF, b 10 / c 8.8 / s 0)
//
// Children should paint with `ink` (Text/Rectangle colours) or multiply their
// opacity by `inkOpacity` (white SVG images), so every element going through
// the same level ends up with an identical look.
Item {
    id: root

    property string level: "primary"
    // Scales the level's base opacity (pressed and disabled states).
    property real emphasis: 1.0
    // 0..1: raises the base opacity toward fully opaque (hover).
    property real lift: 0
    // Layer texture size relative to the item's logical size.
    property real supersample: 2 * Screen.devicePixelRatio

    readonly property bool secondary: level === "secondary"
    readonly property color ink: secondary ? "#08FFFFFF" : "#FFFFFFFF"
    readonly property real inkOpacity: secondary ? 8 / 255 : 1.0
    readonly property real baseOpacity: secondary ? 1.0 : 0.44

    opacity: (baseOpacity + (1 - baseOpacity) * lift) * emphasis

    layer.enabled: visible && opacity > 0 && width > 0 && height > 0
    layer.smooth: true
    layer.textureSize: Qt.size(Math.ceil(width * supersample), Math.ceil(height * supersample))
    layer.effect: MultiEffect {
        brightness: root.secondary ? 10.0 : 0.8
        contrast: root.secondary ? 8.8 : 0.07
        saturation: root.secondary ? 0.0 : 1.0
    }
}
