import QtQuick
import QtQuick.Effects
import org.kde.plasma.components as PlasmaComponents3

// Static vibrant label for small text (times, badge). Uses exactly the text
// pipeline of the full-player title in ScrollingText: a Plasma Label with its
// own 3x layer and nearest sampling. Text routed through AmVibrant's shared,
// bilinear-smoothed layer looked grainy in Plasma under the secondary recipe's
// high contrast; this path matches the title, which renders clean.
PlasmaComponents3.Label {
    id: control

    property string level: "secondary"
    property real emphasis: 1.0
    readonly property bool secondary: level === "secondary"

    textFormat: Text.PlainText
    color: secondary ? "#08FFFFFF" : "white"
    opacity: (secondary ? 1.0 : 0.44) * emphasis

    layer.enabled: visible && width > 0 && height > 0
    layer.smooth: false
    layer.textureSize: Qt.size(Math.ceil(width * 3), Math.ceil(height * 3))
    layer.effect: MultiEffect {
        brightness: control.secondary ? 10.0 : 0.8
        contrast: control.secondary ? 8.8 : 0.07
        saturation: control.secondary ? 0.0 : 1.0
    }
}
