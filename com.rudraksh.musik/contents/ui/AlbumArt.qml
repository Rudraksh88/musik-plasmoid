import QtQuick 2.15
import Qt5Compat.GraphicalEffects

// Album cover that crossfades with a subtle scale-up whenever the art changes,
// instead of popping in abruptly on song change. Double-buffered: the incoming
// art loads into the hidden image, then fades in over the outgoing one.
//
// Motion: opacity crossfade + scale 0.94 -> 1, easing cubic-bezier(0.22,1,0.36,1)
// (same focus-pull family as the song-title reveal, for a cohesive swap).
//
// Art that looks the same as what is on screen cuts over without the swap,
// even under a new url: some players (fooyin) write a fresh cover file for
// every track, so songs from one album arrive with different urls.
Item {
    id: root

    property url source
    property url fallback
    property real radius: 0
    property int fillMode: Image.PreserveAspectFit
    // Scale the incoming art grows/shrinks from during a swap.
    property real swapScaleFrom: 0.94
    // Fade the incoming art in on top of the outgoing one, which stays fully
    // opaque until the swap ends, so the cover is never partly transparent
    // mid-swap (anything layered on it, like a blurred copy, would show
    // through). Off: the classic crossfade, both images fading at once.
    property bool overlapSwap: false

    readonly property url _target: (source && String(source).length) ? source : fallback

    // Which image currently holds the visible art; the other is the loader.
    property bool _frontIsA: true
    property bool _pending: false
    property bool _primed: false
    // The art on screen, or the art fading in to replace it.
    property string _shown: ""

    on_TargetChanged: if (_primed) _retarget()
    Component.onCompleted: {
        imgA.source = _target
        imgA.opacity = 1
        imgB.opacity = 0
        _frontIsA = true
        _shown = String(_target)
        printer.loadImage(_target)
        _primed = true
    }

    // Players often drop the art for a moment on song change, then send the
    // same art back (next song on the same album). Hold the empty state
    // briefly so that blip never swaps the cover out and in again.
    Timer {
        id: fallbackHold
        interval: 400
        onTriggered: root._begin()
    }

    function _retarget() {
        fallbackHold.stop()
        if (String(_target) === _shown) {
            // Same art as on screen: drop any half-loaded swap, nothing to animate.
            _pending = false
            return
        }
        if (String(_target) === String(fallback))
            fallbackHold.restart()
        else
            _begin()
    }

    // Load the new art into the back image; reveal once it has decoded.
    function _begin() {
        crossfade.stop()
        var back = _frontIsA ? imgB : imgA
        var front = _frontIsA ? imgA : imgB
        front.opacity = 1            // normalise in case a swap was mid-flight
        back.opacity = 0
        _shown = String(front.source)
        // The back image's old art is off screen for good: free its copy.
        var old = String(back.source)
        if (old.length && old !== _shown && old !== String(_target))
            printer.unloadImage(old)
        back.artPrint = null
        back.source = _target
        printer.loadImage(_target)
        _pending = true
        _tryReveal()
    }

    // Reveal once the back image has decoded and the printer holds the art.
    function _tryReveal() {
        var back = _frontIsA ? imgB : imgA
        if (_pending && back.status === Image.Ready && !printer.isImageLoading(back.source))
            _reveal()
    }

    function _reveal() {
        if (!_pending)
            return
        _pending = false
        var back = _frontIsA ? imgB : imgA
        var front = _frontIsA ? imgA : imgB
        _shown = String(back.source)
        back.artPrint = _print(back.source)
        if (!front.artPrint)
            front.artPrint = _print(front.source)
        if (_samePicture(back.artPrint, front.artPrint)) {
            // Same picture as on screen: cut over invisibly, no swap.
            back.scale = 1
            back.opacity = 1
            front.opacity = 0
            front.scale = 1
            _frontIsA = !_frontIsA
            return
        }
        back.scale = root.swapScaleFrom
        back.opacity = 0
        if (root.overlapSwap) {
            back.z = 1
            front.z = 0
        }
        fadeIn.target = back
        zoomIn.target = back
        fadeOut.target = front
        fadeOut.to = root.overlapSwap ? 1 : 0
        crossfade.restart()
    }

    // Tiny downscaled copy of an art's pixels, to tell whether two covers
    // are the same picture. The printer keeps its own copy of each art on
    // screen, so this still works after a player deletes the old cover file.
    function _print(url) {
        if (!printer.available || !printer.isImageLoaded(url))
            return null
        var ctx = printer.getContext("2d")
        ctx.clearRect(0, 0, printer.width, printer.height)
        ctx.drawImage(url, 0, 0, printer.width, printer.height)
        var data = ctx.getImageData(0, 0, printer.width, printer.height).data
        var out = new Array(data.length)
        for (var i = 0; i < data.length; i++)
            out[i] = data[i]
        return out
    }

    // Mean per-channel difference: 0 for the same file, ~1-2 for the same
    // cover re-encoded, tens for different covers.
    function _samePicture(a, b) {
        if (!a || !b || a.length !== b.length)
            return false
        var sum = 0
        for (var i = 0; i < a.length; i++)
            sum += Math.abs(a[i] - b[i])
        return sum / a.length < 6
    }

    Canvas {
        id: printer
        width: 16
        height: 16
        visible: false
        renderTarget: Canvas.Image
        onImageLoaded: root._tryReveal()
    }

    Image {
        id: imgA
        anchors.fill: parent
        fillMode: root.fillMode
        asynchronous: true
        cache: true
        property var artPrint: null
        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: Rectangle { width: imgA.width; height: imgA.height; radius: root.radius }
        }
        onStatusChanged: if (status === Image.Ready) root._tryReveal()
    }

    Image {
        id: imgB
        anchors.fill: parent
        fillMode: root.fillMode
        asynchronous: true
        cache: true
        opacity: 0
        property var artPrint: null
        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: Rectangle { width: imgB.width; height: imgB.height; radius: root.radius }
        }
        onStatusChanged: if (status === Image.Ready) root._tryReveal()
    }

    ParallelAnimation {
        id: crossfade
        onFinished: {
            // The freshly revealed image is now the front.
            root._frontIsA = !root._frontIsA
            var back = root._frontIsA ? imgB : imgA
            back.opacity = 0
            back.scale = 1
        }

        NumberAnimation {
            id: fadeIn
            property: "opacity"; to: 1; duration: 520
            easing.type: Easing.Bezier
            easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1]
        }
        NumberAnimation {
            id: zoomIn
            property: "scale"; to: 1; duration: 620
            easing.type: Easing.Bezier
            easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1]
        }
        NumberAnimation {
            id: fadeOut
            property: "opacity"; to: 0; duration: 420
            easing.type: Easing.Bezier
            easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1]
        }
    }
}
