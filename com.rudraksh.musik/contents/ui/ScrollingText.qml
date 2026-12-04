import QtQuick 2.15
import QtQuick.Layouts 1.15
import org.kde.plasma.components as PlasmaComponents3
import QtQuick.Effects
import Qt5Compat.GraphicalEffects

Item {
    id: root

    enum OverflowBehaviour {
        AlwaysScroll,
        ScrollOnMouseOver,
        StopScrollOnMouseOver
    }

    property int overflowBehaviour: ScrollingText.OverflowBehaviour.AlwaysScroll
    property color textColor: "#A8FFFFFF" // Default color
    property string text: ""
    property string spacing: "          "
    property int maxWidth: 200 * units.devicePixelRatio
    property int speed: 5
    property alias font: mainText.font
    property int horizontalAlignment: Text.AlignLeft
    property var hoveredOnPlasmoid: false
    property var fullRepresentation: false
    property bool accented: false
    // Apple Music style vibrancy override: "" keeps the classic look,
    // "primary" / "secondary" follow AmVibrant's recipes for both text copies.
    property string vibrancy: ""
    readonly property bool vibrant: vibrancy !== ""
    readonly property bool vibrantSecondary: vibrancy === "secondary"

    readonly property bool shouldScroll: textMetrics.width > width
    readonly property int scrollDuration: shouldScroll ? ((25 * (11 - speed) + 25) * text.length) : 0

    // Properties for smooth dampening
    property real scrollPixelsPerMs: shouldScroll ? (mainText.width + spacerText.width) / scrollDuration : 0
    property real lastPauseX: 0
    property real dampingDuration: 800 // ms to slow down after unhover

    width: Math.ceil(Math.min(maxWidth, textMetrics.width))
    height: Math.ceil(mainText.height)
    clip: true

    // Edge fade mask. Right edge fades whenever the text overflows;
    // left edge fades only while the text is scrolling / displaced, and
    // eases out once it has settled back at the start position.
    readonly property bool textSettled: !normalScrollAnimation.running
                                        && !dampingAnimation.running
                                        && scrollContainer.x >= -0.5
    property real leftFade: shouldScroll && !textSettled ? 1 : 0
    Behavior on leftFade {
        NumberAnimation {
            duration: 200
            easing.type: Easing.OutQuad
        }
    }
    readonly property real fadeRatio: Math.min(0.2, 24 / Math.max(width, 1))

    layer.enabled: shouldScroll
    layer.smooth: false
    layer.effect: OpacityMask {
        maskSource: Rectangle {
            width: root.width
            height: root.height
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 1.0 - root.leftFade) }
                GradientStop { position: root.fadeRatio; color: "black" }
                GradientStop { position: 1.0 - root.fadeRatio; color: "black" }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
    }

    Layout.preferredHeight: height
    Layout.preferredWidth: width
    Layout.alignment: Qt.AlignHCenter

    TextMetrics {
        id: textMetrics
        font: mainText.font
        text: root.text
    }

    readonly property bool shouldPauseScrolling: {
        if (!shouldScroll) return true
        if (overflowBehaviour === ScrollingText.OverflowBehaviour.AlwaysScroll) {
            return false
        } else if (overflowBehaviour === ScrollingText.OverflowBehaviour.ScrollOnMouseOver) {
            return !hoveredOnPlasmoid
        } else {
            return hoveredOnPlasmoid
        }
    }

    // Force a repositioning timer - helps with compositor restarts
    Timer {
        id: startupTimer
        interval: 100
        repeat: false
        running: true
        onTriggered: {
            // Initial positioning
            resetTextPosition()

            // Start animation if appropriate
            updateScrollingState()
        }
    }

    // Watch for changes to scrolling state
    onShouldPauseScrollingChanged: {
        updateScrollingState()
    }

    // Handle text changes
    onTextChanged: {
        // Reset position and update scrolling
        resetTextPosition()
        updateScrollingState()
    }

    // Track changes for fullRepresentation
    onFullRepresentationChanged: {
        // When switching between representations, reset state
        resetTextPosition()
        updateScrollingState()
    }

    // Fix for when the width changes. Width changes when the text metrics
    // settle — e.g. fonts finish loading or the album-art column gets its
    // real size after a plasmashell restart. Always re-validate so the text
    // isn't left parked off-screen / clipped (the old guard only handled the
    // non-scrolling case, so a late settle while shouldScroll stayed broken
    // until play/pause forced an update).
    onWidthChanged: {
        resetTextPosition()
        updateScrollingState()
    }

    // When the item (re)appears — e.g. the popup opens after a shell restart —
    // re-validate position once the layout has settled. Watching our own
    // visibility is more reliable than the parent's, since wrappers like
    // SongSwapText reparent us.
    onVisibleChanged: {
        if (visible) {
            shellRestartTimer.restart()
        }
    }

    // Timer to handle shell restarts
    Timer {
        id: shellRestartTimer
        interval: 50
        repeat: false
        onTriggered: {
            // Reposition text and restart animation
            resetTextPosition()
            updateScrollingState()
        }
    }

    // // Polling timer to detect stuck text
    // Timer {
    //     id: safetyCheckTimer
    //     interval: 2000
    //     repeat: true
    //     running: root.visible && shouldScroll
    //     onTriggered: {
    //         // If text is stuck off-screen, reset it
    //         if (scrollContainer.x < -mainText.width) {
    //             // Text is too far left, reset
    //             resetTextPosition()
    //             updateScrollingState()
    //         }
    //     }
    // }

    Item {
        id: scrollContainer
        width: childrenRect.width
        height: mainText.height
        x: 0

        Row {
            id: textRow
            spacing: 0

            PlasmaComponents3.Label {
                id: mainText
                text: root.text
                color: root.vibrant ? (root.vibrantSecondary ? "#08FFFFFF" : "white")
                                    : fullRepresentation ? root.textColor : 'white'
                opacity: root.vibrant ? (root.vibrantSecondary ? 1.0 : 0.44)
                                      : fullRepresentation ? accented ? 1.0 : 0.44 : hoveredOnPlasmoid ? 0.55 : 0.44
                Behavior on opacity {
                    NumberAnimation {
                        duration: 200
                    }
                }

                // layer.enabled: !fullRepresentation

                // Only enable when text doesnt have accent color
                layer.enabled: root.vibrant || !accented
                // Plasma may reposition the whole compact applet by a
                // fractional scene pixel when neighbouring applets resize.
                // Bilinear sampling then softens this cached text layer even
                // though the label itself has integer-local coordinates.
                layer.smooth: false
                layer.textureSize: Qt.size(Math.ceil(width * 3), Math.ceil(height * 3))
                layer.effect: MultiEffect {
                    brightness: root.vibrantSecondary ? 10.0 : 0.8
                    contrast: root.vibrantSecondary ? 8.8 : 0.07
                    saturation: root.vibrantSecondary ? 0.0 : 1.0
                }
            }

            PlasmaComponents3.Label {
                id: spacerText
                text: root.spacing
                color: fullRepresentation ? root.textColor : 'white'
                font: mainText.font
                visible: root.shouldScroll
            }

            PlasmaComponents3.Label {
                id: duplicateText
                text: root.text
                color: mainText.color
                font: mainText.font
                visible: root.shouldScroll

                opacity: mainText.opacity
                Behavior on opacity {
                    NumberAnimation {
                        duration: 200
                    }
                }

                // layer.enabled: !fullRepresentation
                layer.enabled: root.vibrant || !accented
                layer.smooth: false
                layer.textureSize: Qt.size(Math.ceil(width * 3), Math.ceil(height * 3))
                layer.effect: MultiEffect {
                    // Vibrancy mode mirrors mainText so both copies match while scrolling.
                    brightness: root.vibrant ? (root.vibrantSecondary ? 10.0 : 0.8) : 0.88
                    contrast: root.vibrant ? (root.vibrantSecondary ? 8.8 : 0.07) : 0.08
                    saturation: root.vibrant ? (root.vibrantSecondary ? 0.0 : 1.0) : 1.6
                }
            }
        }

        // Main scrolling animation
        NumberAnimation {
            id: normalScrollAnimation
            target: scrollContainer
            property: "x"
            from: 0
            to: -(mainText.width + spacerText.width)
            duration: root.scrollDuration
            loops: Animation.Infinite
            running: false
            easing.type: Easing.Linear

            onStopped: {
                if (root.visible && shouldScroll && !shouldPauseScrolling) {
                    // If animation should still be running,
                    // make sure it restarts from a valid position
                    if (scrollContainer.x <= -mainText.width) {
                        scrollContainer.x = 0
                    }
                    normalScrollAnimation.from = scrollContainer.x
                    normalScrollAnimation.start()
                }
            }
        }

        // Damping animation for smooth slowdown
        NumberAnimation {
            id: dampingAnimation
            target: scrollContainer
            property: "x"
            duration: root.dampingDuration
            easing.type: Easing.OutQuad
            running: false

            onFinished: {
                // If text is already scrolled past the beginning
                if (scrollContainer.x <= -mainText.width) {
                    // Reset to beginning
                    scrollContainer.x = 0
                }
            }
        }
    }

    // Reset text position based on alignment
    function resetTextPosition() {
        if (scrollContainer) {
            // Stop animations first
            normalScrollAnimation.stop()
            dampingAnimation.stop()

            // Reset to correct position
            scrollContainer.x = horizontalAlignment === Text.AlignHCenter ?
                Math.round(Math.min(0, (root.width - textMetrics.width) / 2)) : 0
        }
    }

    // Update animation state based on current conditions
    function updateScrollingState() {
        // Only apply damping in compact mode when unhovering
        if (!shouldScroll) {
            normalScrollAnimation.stop()
            dampingAnimation.stop()
            return
        }

        if (shouldPauseScrolling) {
            // We're pausing
            if (!fullRepresentation && !hoveredOnPlasmoid) {
                // Only apply damping in compact mode on unhover
                applyDamping()
            } else {
                // Just stop without damping
                normalScrollAnimation.stop()
            }
        } else {
            // We're starting or resuming scrolling
            startScrolling()
        }
    }

    // Apply damping animation
    function applyDamping() {
        normalScrollAnimation.stop()

        // Determine damping direction
        var fullCycleDistance = mainText.width + spacerText.width
        var distanceToBeginning = Math.abs(scrollContainer.x)
        var distanceToEnd = Math.abs(-fullCycleDistance - scrollContainer.x)

        // Choose nearest endpoint
        if (distanceToBeginning <= distanceToEnd) {
            dampingAnimation.to = 0
        } else {
            dampingAnimation.to = -fullCycleDistance
        }

        dampingAnimation.from = scrollContainer.x
        dampingAnimation.duration = Math.min(dampingDuration,
            Math.abs(dampingAnimation.to - dampingAnimation.from) / scrollPixelsPerMs * 1.5)

        dampingAnimation.start()
    }

    // Start scrolling animation
    function startScrolling() {
        dampingAnimation.stop()

        // Adjust position if needed
        if (scrollContainer.x <= -mainText.width) {
            scrollContainer.x = 0
        }

        normalScrollAnimation.from = scrollContainer.x
        normalScrollAnimation.duration = root.scrollDuration
        normalScrollAnimation.start()
    }

    // Public function to trigger reset (from outside)
    function forceUpdateScroll() {
        resetTextPosition()
        updateScrollingState()
    }
}
