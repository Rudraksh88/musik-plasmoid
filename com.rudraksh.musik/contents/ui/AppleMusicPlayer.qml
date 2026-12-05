import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Window
import Qt5Compat.GraphicalEffects
import org.kde.kirigami as Kirigami
import org.kde.ksvg as KSvg
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.mpris as Mpris

// Apple Music style full player. Replaces the classic full representation
// wholesale while `appleMusicStyle` is on.
//
// Two looks share one layout:
//   regular  - inset rounded album art on the Plasma glass, left-aligned text
//   fullArt  - art bleeds to the frame edges; a colour sampled from the art's
//              bottom band fades up over it (with a progressive blur) and
//              fills the rest of the popup.
//
// Proportions are measured off Apple Music's iPhone Now Playing screen in
// points (a 430 pt wide phone) and scaled by `pt`. The control cluster, title
// down to volume, is anchored to the bottom edge. Resizing the popup taller
// opens the cluster's gaps toward the phone's spacing; everything beyond that
// goes to the art region. In full-art mode the art itself is never cropped or
// clipped: below its edge it continues as a mirrored copy that is only ever
// seen blurred (like iOS's background extension effect), so the title still
// sits over a fading continuation of the art, like the portrait shots.
//
// Every foreground element is vibrant (AmVibrant for shapes and icons,
// AmLabel / ScrollingText for text): primary for the title, filled track
// segments and transport glyphs; secondary for the artist, times, the dimmed
// remaining rail, volume icons and the waveform.
//
// The item is meant to sit at -10 margins inside the full representation,
// like the classic column, where its edges land exactly on the popup
// window's edges (measured: the progress bar sits `pad` from the visible
// edge on both sides). In full-art mode the content fills it, clipped to the
// surface's shape (the squircle better_blur_dx gives popups, read from
// kwinrc), and AmGlassEdge redraws the surface's outline and glass light on
// top, since Plasma paints its own behind the content.
Item {
    id: root

    // Player.qml instance.
    property var media
    property bool fullArt: false
    // Whether the popup is open; pauses polling and animation when closed.
    property bool expanded: true
    // Colour the art fades into (full-art mode).
    property color backdropColor: "#2c2c2e"
    // Six art colours for the dynamic backdrop (see main.qml getArtPalette).
    property var artPalette: []
    // Full-art options: drifting colour blobs instead of a flat colour, and a
    // fade edge that rises and falls with the music.
    property bool dynamicBackdrop: true
    property bool musicWave: true
    // Glass light (bell rim and glow) on the surface edge over full-bleed art.
    property bool glassRim: true
    // Small now-playing bars beside the title.
    property bool waveIndicator: true
    property int textSwapDir: 0
    property int scrollingSpeed: 3

    signal previousRequested()
    signal nextRequested()

    readonly property bool playing: media && media.playbackStatus === Mpris.PlaybackStatus.Playing

    // ---- Surface fit
    // The card fills the item, and the item's edge is the window's edge.
    readonly property real inset: 0
    readonly property real surfaceOutset: 0
    // Foreground offset, kept on whole pixels so text stays crisp.
    readonly property real fgOffset: Math.ceil(inset)

    // Surface shape. Zephyr's dialog frame (dialogs/background.svg) paints no
    // body in its corners, so a popup's visible corner is better_blur_dx's
    // squircle blur (MenuRadius, SquircleExponent), drawn here as a cubic
    // corner. Without that effect's squircle popups: the theme's corner.
    KSvg.Svg {
        id: frameSvg
        imagePath: "dialogs/background"
    }
    readonly property real themeCornerRadius: {
        const corner = frameSvg.elementSize("topleft")
        return corner && corner.width > 0 ? corner.width : 14
    }
    property bool surfaceSquircle: false
    property real surfaceSquircleRadius: 16
    property real surfaceSquircleExponent: 2.8465
    readonly property real surfaceRadius: surfaceSquircle ? surfaceSquircleRadius : themeCornerRadius
    // Cubic handle matching the superellipse: exponent = -ln2 / ln(0.5 + 0.375 k).
    readonly property real surfaceHandle: surfaceSquircle
        ? (Math.pow(2, -1 / Math.max(1.01, surfaceSquircleExponent)) - 0.5) / 0.375
        : 0.5523

    P5Support.DataSource {
        id: kwinSurface
        engine: "executable"
        readonly property string group: "--file kwinrc --group Effect-better-blur-dx"
        Component.onCompleted: connectSource("sh -c 'kreadconfig6 --file kwinrc --group Plugins --key better_blur_dxEnabled --default false; "
            + "kreadconfig6 " + group + " --key MenuSquircle --default false; "
            + "kreadconfig6 " + group + " --key MenuRadius --default 16; "
            + "kreadconfig6 " + group + " --key SquircleExponent --default 2.8465'")
        onNewData: (sourceName, data) => {
            disconnectSource(sourceName)
            const lines = String(data["stdout"] || "").trim().split("\n")
            if (lines.length < 4)
                return
            root.surfaceSquircle = lines[0].trim() === "true" && lines[1].trim() === "true"
            root.surfaceSquircleRadius = Number(lines[2]) > 0 ? Number(lines[2]) : 16
            root.surfaceSquircleExponent = Number(lines[3]) > 1 ? Number(lines[3]) : 2.8465
        }
    }

    // ---- Scale: 1 pt of the reference phone in card pixels.
    readonly property real cardWidth: Math.max(0, width - 2 * inset)
    readonly property real cardHeight: Math.max(0, height - 2 * inset)
    readonly property real pt: cardWidth / 430
    readonly property real pad: Math.round(32 * pt)
    readonly property real contentWidth: Math.max(0, cardWidth - 2 * pad)

    // ---- Typography: SF Pro when installed, then Inter Variable, then the system font.
    readonly property var installedFamilies: Qt.fontFamilies()
    function pickFamily(candidates) {
        for (const family of candidates) {
            if (installedFamilies.indexOf(family) >= 0)
                return family
        }
        return Kirigami.Theme.defaultFont.family
    }
    readonly property string textFamily: pickFamily(["SF Pro Text", "SF Pro", "Inter Variable"])
    readonly property string displayFamily: pickFamily(["SF Pro Display", "SF Pro", "Inter Variable"])

    // Reference: title SF Pro Display Semibold ~21 pt, artist Display Regular
    // 20 pt, both at default tracking; times SF Pro Text Medium 12 pt.
    readonly property font titleFont: Qt.font({
        family: displayFamily,
        pixelSize: Math.max(8, Math.round(21 * pt)),
        weight: Font.DemiBold
    })
    readonly property font artistFont: Qt.font({
        family: displayFamily,
        pixelSize: Math.max(8, Math.round(20 * pt)),
        weight: Font.Normal
    })
    readonly property font timeFont: Qt.font({
        family: textFamily,
        // A touch above the reference's 12 pt, which reads small on a desktop.
        pixelSize: Math.max(11, Math.round(12 * pt) + 1),
        weight: Font.Medium,
        features: { "tnum": 1 }
    })
    readonly property font badgeFont: Qt.font({
        family: textFamily,
        pixelSize: Math.max(9, Math.round(11 * pt)),
        weight: Font.DemiBold
    })

    // ---- Element sizes
    readonly property real railThickness: 6.5 * pt
    readonly property real railActiveThickness: 10.5 * pt
    readonly property real railStretch: Math.round(9 * pt)
    readonly property real sliderHeight: Math.round(26 * pt)
    // Glyph boxes sized so the drawn glyphs match the reference: pause 39 pt
    // tall (play 34 pt), skip 39 x 22 pt.
    readonly property real playIconHeight: Math.round(43.7 * pt)
    readonly property real skipIconHeight: Math.round(23 * pt)
    readonly property real buttonSize: Math.round(playIconHeight * 1.6)
    readonly property real timesGap: Math.round(2 * pt)

    // ---- Vertical layout (card coordinates), bottom up
    readonly property real phoneHeight: cardWidth * 932 / 430
    readonly property real artTitleGap: Math.round(24 * pt)
    // Space above the title at the minimum height: full art keeps the title
    // over the lower quarter of the square art.
    readonly property real minArtRegion: fullArt ? Math.round(cardWidth * 0.76)
                                                 : pad + contentWidth + artTitleGap
    readonly property real headerHeight: titleSwap.height + artistSwap.height

    function lerp(a, b, t) {
        return a + (b - a) * t
    }
    // Compact value -> the phone's, in pt.
    function gapArtistToProgress(t) { return lerp(8, 30, t) * pt }
    function gapTimesToTransport(t) { return lerp(54, 78, t) * pt }   // to the transport centre
    function gapTransportToVolume(t) { return lerp(80, 108, t) * pt }  // centre to centre
    // The phone's 112 pt here also holds its bottom icon row, which this
    // player doesn't have, so the volume row sits closer to the edge.
    function gapVolumeToBottom(t) { return lerp(36, 46, t) * pt }     // volume centre to edge
    function clusterHeight(t) {
        return headerHeight + gapArtistToProgress(t) + sliderHeight + timesGap + timesRow.height
               + gapTimesToTransport(t) + gapTransportToVolume(t) + gapVolumeToBottom(t)
    }

    readonly property real minCardHeight: minArtRegion + clusterHeight(0)
    // 0 at the minimum height, 1 once the popup reaches a phone's aspect.
    readonly property real portrait: Math.max(0, Math.min(1,
        (cardHeight - minCardHeight) / Math.max(1, phoneHeight - minCardHeight)))

    readonly property real volumeCenterY: cardHeight - gapVolumeToBottom(portrait)
    readonly property real transportCenterY: volumeCenterY - gapTransportToVolume(portrait)
    readonly property real timesBottomY: transportCenterY - gapTimesToTransport(portrait)
    readonly property real sliderY: timesBottomY - timesRow.height - timesGap - sliderHeight
    readonly property real headerY: sliderY - gapArtistToProgress(portrait) - headerHeight

    implicitHeight: Math.ceil(minCardHeight) + 2 * inset

    // ---- Art geometry
    // Full art: a full square at the top, never cropped. The colour turns
    // opaque just above the progress bar, but never above the art's own
    // bottom edge, so the whole art is always drawn.
    readonly property real fadeEndY: Math.round(Math.max(cardWidth,
        sliderY + (sliderHeight - railActiveThickness) / 2))
    // The fade starts a little above the title, and no lower than the art's
    // last quarter, however tall the popup gets.
    readonly property real fadeStartY: Math.max(0, Math.min(headerY - cardWidth * 0.28, cardWidth * 0.75))
    // Progressive blur: starts above the colour and is at full strength by the
    // art's bottom edge, so that edge and the mirrored extension below it are
    // only ever seen blurred.
    readonly property real blurFromY: Math.max(0, Math.min(fadeStartY - cardWidth * 0.08, cardWidth * 0.62))
    readonly property real blurToY: Math.min(cardWidth, Math.max(blurFromY + cardWidth * 0.2,
        fadeStartY + (fadeEndY - fadeStartY) * 0.6))
    // Mirrored continuation below the art: down to the opaque colour, plus a
    // margin so the blur never samples past its end.
    readonly property real extensionHeight: fullArt ? Math.max(0, fadeEndY - cardWidth) + 64 : 0
    readonly property real artSize: fullArt ? cardWidth : contentWidth
    readonly property real artX: fullArt ? 0 : pad
    // Regular: extra height centres the art in the space above the title.
    readonly property real artY: fullArt ? 0
                                         : pad + Math.max(0, headerY - artTitleGap - pad - contentWidth) * 0.5
    readonly property real artRadius: fullArt ? 0 : Math.round(artSize * 0.032)

    // Geometry animates only while switching looks, not while the popup is
    // being resized.
    property bool morphing: false
    onFullArtChanged: {
        morphing = true
        morphTimer.restart()
    }
    Timer {
        id: morphTimer
        interval: 700
        onTriggered: root.morphing = false
    }

    property color backdrop: backdropColor
    Behavior on backdrop {
        ColorAnimation { duration: 700; easing.type: Easing.OutCubic }
    }
    readonly property color backdropDeep: Qt.darker(backdrop, 1.3)

    function tint(alpha) {
        return Qt.rgba(backdrop.r, backdrop.g, backdrop.b, alpha)
    }
    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t,
                       a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t)
    }
    // Sine ease-in-out: zero slope at both ends, so a gradient built on it has
    // no visible start or end line.
    function ease(t) {
        return 0.5 - 0.5 * Math.cos(Math.PI * Math.max(0, Math.min(1, t)))
    }

    property real animatedArtRadius: artRadius
    Behavior on animatedArtRadius {
        enabled: root.morphing
        NumberAnimation { duration: 560; easing.type: Easing.Bezier; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
    }

    // Device-pixel snapping in window coordinates, for small shapes whose
    // antialiased corners otherwise land on different sub-pixel phases (the
    // layout is fractional at 1.5x and above). Plasma places the popup's
    // content inside its window without this item's own x/y changing, so
    // the scene origin is also refreshed when the window resizes and for a
    // moment after the popup opens, while its layout settles.
    property point sceneOrigin: Qt.point(0, 0)
    function refreshSceneOrigin() {
        const p = mapToItem(null, 0, 0)
        if (p.x !== sceneOrigin.x || p.y !== sceneOrigin.y)
            sceneOrigin = p
    }
    onXChanged: refreshSceneOrigin()
    onYChanged: refreshSceneOrigin()
    onWidthChanged: refreshSceneOrigin()
    onHeightChanged: refreshSceneOrigin()
    onVisibleChanged: refreshSceneOrigin()
    Component.onCompleted: refreshSceneOrigin()
    Connections {
        target: root.Window.window
        function onWidthChanged() { root.refreshSceneOrigin() }
        function onHeightChanged() { root.refreshSceneOrigin() }
    }
    Timer {
        id: originSettle
        interval: 120
        repeat: true
        property int ticks: 0
        onTriggered: {
            root.refreshSceneOrigin()
            if (++ticks >= 6) {
                stop()
                ticks = 0
            }
        }
    }
    function snapLength(v) {
        const d = Screen.devicePixelRatio || 1
        return Math.round(v * d) / d
    }
    function snapX(v) {
        const d = Screen.devicePixelRatio || 1
        return Math.round((v + sceneOrigin.x) * d) / d - sceneOrigin.x
    }
    function snapY(v) {
        const d = Screen.devicePixelRatio || 1
        return Math.round((v + sceneOrigin.y) * d) / d - sceneOrigin.y
    }

    function formatTime(microseconds) {
        const total = Math.max(0, Math.floor(microseconds / 1000000))
        const hours = Math.floor(total / 3600)
        const minutes = Math.floor((total % 3600) / 60)
        const seconds = total % 60
        const ss = seconds < 10 ? "0" + seconds : String(seconds)
        if (hours > 0)
            return hours + ":" + (minutes < 10 ? "0" + minutes : minutes) + ":" + ss
        return minutes + ":" + ss
    }

    readonly property real songLength: media ? media.songLength : 0
    readonly property real shownPosition: progress.showingDrag ? progress.dragValue * songLength
                                                               : (media ? media.songPosition : 0)

    Timer {
        interval: 200
        repeat: true
        running: root.playing && root.expanded && !progress.pressed
        onTriggered: root.media.updatePosition()
    }
    onExpandedChanged: {
        if (expanded && media)
            media.updatePosition()
        if (expanded) {
            originSettle.ticks = 0
            originSettle.restart()
        }
    }

    // ------------------------------------------------------------------
    // Stage: backdrop, art, progressive blur and colour fade. Clipped to the
    // frame shape only in full-art mode, where it touches the edges.
    Item {
        id: stage
        anchors.fill: parent

        layer.enabled: root.fullArt || root.morphing
        layer.effect: OpacityMask {
            maskSource: Item {
                width: stage.width
                height: stage.height
                AmSquircleShape {
                    x: -root.surfaceOutset
                    y: -root.surfaceOutset
                    width: stage.width + 2 * root.surfaceOutset
                    height: stage.height + 2 * root.surfaceOutset
                    radius: root.surfaceRadius
                    handle: root.surfaceHandle
                    fillColor: "black"
                }
            }
        }

        Item {
            id: card
            x: root.inset
            y: root.inset
            width: root.cardWidth
            height: root.cardHeight

            // Flat colour where the art has faded out, deepening gently toward
            // the bottom (eased from zero slope so it adds no line of its own).
            Rectangle {
                id: backdropFill
                anchors.fill: parent
                opacity: root.fullArt ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    NumberAnimation { duration: 450; easing.type: Easing.OutCubic }
                }

                readonly property real deepenFrom: Math.min(0.98, root.fadeEndY / Math.max(1, height))
                function stopAt(k) {
                    return deepenFrom + (1 - deepenFrom) * k
                }

                gradient: Gradient {
                    GradientStop { position: 0.0; color: root.backdrop }
                    GradientStop { position: backdropFill.stopAt(0.00); color: root.backdrop }
                    GradientStop { position: backdropFill.stopAt(0.25); color: root.mix(root.backdrop, root.backdropDeep, root.ease(0.25)) }
                    GradientStop { position: backdropFill.stopAt(0.50); color: root.mix(root.backdrop, root.backdropDeep, root.ease(0.50)) }
                    GradientStop { position: backdropFill.stopAt(0.75); color: root.mix(root.backdrop, root.backdropDeep, root.ease(0.75)) }
                    GradientStop { position: 1.0; color: root.backdropDeep }
                }
            }

            // Full art is clipped where the colour turns opaque.
            Item {
                id: artViewport
                width: root.cardWidth
                height: root.fullArt ? root.fadeEndY : root.cardHeight
                clip: root.fullArt

                Item {
                    id: artFrame
                    x: root.artX
                    y: root.artY
                    width: root.artSize
                    height: root.artSize

                    Behavior on x {
                        enabled: root.morphing
                        NumberAnimation { duration: 560; easing.type: Easing.Bezier; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
                    }
                    Behavior on y {
                        enabled: root.morphing
                        NumberAnimation { duration: 560; easing.type: Easing.Bezier; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
                    }
                    Behavior on width {
                        enabled: root.morphing
                        NumberAnimation { duration: 560; easing.type: Easing.Bezier; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
                    }
                    Behavior on height {
                        enabled: root.morphing
                        NumberAnimation { duration: 560; easing.type: Easing.Bezier; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
                    }

                    // Soft lift under the inset art.
                    layer.enabled: !root.fullArt && !root.morphing
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: Qt.rgba(0, 0, 0, 0.3)
                        shadowBlur: 0.9
                        shadowVerticalOffset: 6
                        blurMax: 32
                        autoPaddingEnabled: true
                    }

                    AlbumArt {
                        id: art
                        anchors.fill: parent
                        clip: true
                        source: (root.media && root.media.artUrl) || Qt.resolvedUrl("assets/default_album_art.svg")
                        fallback: Qt.resolvedUrl("assets/default_album_art.svg")
                        radius: root.animatedArtRadius
                        fillMode: root.fullArt ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                        // Full bleed settles in from slightly larger, so the swap
                        // never exposes the edges.
                        swapScaleFrom: root.fullArt ? 1.04 : 0.94
                        // Never partly transparent mid-swap: the blurred
                        // extension below would show the art's hard bottom edge.
                        overlapSwap: true
                    }
                }

                // Background extension: the art continues below its bottom
                // edge as a vertically mirrored copy (stretched if the gap is
                // taller than the art). It feeds only the blur below and is
                // never drawn sharp.
                Item {
                    id: extendedArt
                    width: root.artSize
                    height: root.artSize + root.extensionHeight
                    clip: true

                    ShaderEffectSource {
                        width: root.artSize
                        height: root.artSize
                        sourceItem: root.fullArt || root.morphing ? art : null
                    }

                    ShaderEffectSource {
                        id: mirroredArt
                        y: root.artSize
                        width: root.artSize
                        height: Math.max(root.artSize, root.extensionHeight)
                        sourceItem: root.fullArt || root.morphing ? art : null
                        // Flip in place: the copy's top row is the art's bottom row.
                        transform: Scale { origin.y: mirroredArt.height / 2; yScale: -1 }
                    }
                }

                ShaderEffectSource {
                    id: extendedTexture
                    sourceItem: root.fullArt || root.morphing ? extendedArt : null
                    hideSource: true
                    visible: false
                }

                // Progressive blur over art + extension, revealed toward the
                // bottom so detail melts away before the colour takes over.
                Item {
                    id: blurBand
                    width: extendedArt.width
                    height: extendedArt.height
                    opacity: root.fullArt ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity {
                        NumberAnimation { duration: 450; easing.type: Easing.OutCubic }
                    }

                    function stopAt(k) {
                        const h = Math.max(1, height)
                        const from = Math.min(0.98, root.blurFromY / h)
                        const to = Math.max(from + 0.01, Math.min(0.99, root.blurToY / h))
                        return from + (to - from) * k
                    }

                    layer.enabled: visible
                    layer.effect: OpacityMask {
                        maskSource: Rectangle {
                            width: blurBand.width
                            height: blurBand.height
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "transparent" }
                                GradientStop { position: blurBand.stopAt(0.00); color: "transparent" }
                                GradientStop { position: blurBand.stopAt(0.25); color: Qt.rgba(0, 0, 0, root.ease(0.25)) }
                                GradientStop { position: blurBand.stopAt(0.50); color: Qt.rgba(0, 0, 0, root.ease(0.50)) }
                                GradientStop { position: blurBand.stopAt(0.75); color: Qt.rgba(0, 0, 0, root.ease(0.75)) }
                                GradientStop { position: blurBand.stopAt(1.00); color: "black" }
                                GradientStop { position: 1.0; color: "black" }
                            }
                        }
                    }

                    MultiEffect {
                        anchors.fill: parent
                        source: extendedTexture
                        autoPaddingEnabled: false
                        blurEnabled: true
                        blurMax: 64
                        blur: 1.0
                        // Wider spread keeps the mirror's reflected shapes from reading
                        // as a pattern on high-contrast art.
                        blurMultiplier: 2.0
                    }
                }
            }

            // Colour fade over the lower art, eased at both ends. Replaced by
            // the shader backdrop when either full-art option is on.
            Rectangle {
                id: colourFade
                x: 0
                width: root.cardWidth
                y: root.fadeStartY
                height: Math.max(1, root.fadeEndY - root.fadeStartY) + 1
                opacity: root.fullArt && !root.shaderBackdrop ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    NumberAnimation { duration: 450; easing.type: Easing.OutCubic }
                }
                gradient: Gradient {
                    GradientStop { position: 0.000; color: root.tint(root.ease(0.000)) }
                    GradientStop { position: 0.125; color: root.tint(root.ease(0.125)) }
                    GradientStop { position: 0.250; color: root.tint(root.ease(0.250)) }
                    GradientStop { position: 0.375; color: root.tint(root.ease(0.375)) }
                    GradientStop { position: 0.500; color: root.tint(root.ease(0.500)) }
                    GradientStop { position: 0.625; color: root.tint(root.ease(0.625)) }
                    GradientStop { position: 0.750; color: root.tint(root.ease(0.750)) }
                    GradientStop { position: 0.875; color: root.tint(root.ease(0.875)) }
                    GradientStop { position: 1.000; color: root.tint(1.0) }
                }
            }

            // Colour field + fade from the shader: drifting art-colour blobs
            // and/or a music-driven fade edge.
            AmBackdrop {
                anchors.fill: parent
                opacity: root.fullArt && root.shaderBackdrop ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    NumberAnimation { duration: 450; easing.type: Easing.OutCubic }
                }
                fadeStart: root.fadeStartY
                fadeEnd: root.fadeEndY
                base: root.backdrop
                deepen: 1 / 1.3
                paletteColours: root.artPalette
                dynamicColours: root.dynamicBackdrop
                animating: root.playing && root.expanded
                wave: root.musicWave
                spectrum: spectrum
            }
        }
    }

    readonly property bool shaderBackdrop: dynamicBackdrop || musicWave

    // Surface edge over the full-bleed art: outline always, glass light when
    // enabled. Regular mode leaves the surface uncovered, so Plasma's shows.
    // Fills the surface (window) rect: the outline band runs from its edge
    // inwards, so the window never cuts any of it off.
    AmGlassEdge {
        x: -root.surfaceOutset
        y: -root.surfaceOutset
        width: root.width + 2 * root.surfaceOutset
        height: root.height + 2 * root.surfaceOutset
        radius: root.surfaceRadius
        handle: root.surfaceHandle
        light: root.glassRim
        tintSource: glassTint
        opacity: root.fullArt ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation { duration: 450; easing.type: Easing.OutCubic }
        }
    }

    // What the glass light sits on, small and mipmapped: the light takes its
    // hue. Cheap, as stage's own layers are reused, not redrawn.
    ShaderEffectSource {
        id: glassTint
        sourceItem: (root.fullArt || root.morphing) && root.glassRim ? stage : null
        textureSize: Qt.size(Math.max(1, Math.ceil(stage.width / 4)),
                             Math.max(1, Math.ceil(stage.height / 4)))
        mipmap: true
        smooth: true
        visible: false
    }

    AmSpectrum {
        id: spectrum
        active: root.fullArt && root.musicWave && root.playing && root.expanded
        targetPid: root.media ? root.media.pid : 0
        targetNames: root.media ? root.media.names : []
    }

    // ------------------------------------------------------------------
    // Foreground, positioned bottom up (see the vertical layout above).

    // Title, artist and the waveform
    Item {
        id: header
        x: root.fgOffset + root.pad
        y: root.fgOffset + root.headerY
        width: root.contentWidth
        height: root.headerHeight

        Behavior on y {
            enabled: root.morphing
            NumberAnimation { duration: 560; easing.type: Easing.Bezier; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
        }

        // With the bars turned off the title gets their space too.
        readonly property real textWidth: Math.max(0, width - (root.waveIndicator
            ? wave.width + Math.round(14 * root.pt) : 0))

        SongSwapText {
            id: titleSwap
            blockWidth: header.textWidth
            centerContent: false
            dir: root.textSwapDir
            trigger: root.media ? root.media.title : ""

            ScrollingText {
                id: titleText
                vibrancy: "primary"
                fullRepresentation: true
                font: root.titleFont
                speed: root.scrollingSpeed
                maxWidth: header.textWidth
                text: root.media ? root.media.title : ""
            }
        }

        SongSwapText {
            id: artistSwap
            y: titleSwap.height
            blockWidth: header.textWidth
            centerContent: false
            dir: root.textSwapDir
            trigger: root.media ? root.media.artists : ""

            ScrollingText {
                id: artistText
                vibrancy: "secondary"
                fullRepresentation: true
                font: root.artistFont
                speed: root.scrollingSpeed
                maxWidth: header.textWidth
                text: root.media ? root.media.artists : ""
            }
        }

        AmWaveIndicator {
            id: wave
            anchors.right: parent.right
            y: Math.round((titleSwap.height - height) / 2)
            playing: root.playing
            running: root.expanded && root.waveIndicator
            barWidth: 3 * root.pt
            gap: 2.8 * root.pt
            maxHeight: Math.round(16 * root.pt)
            // Hidden while paused (settled dots say nothing). Its slot stays
            // reserved so the title doesn't re-wrap or restart its marquee
            // on every play/pause.
            emphasis: root.waveIndicator && root.playing ? 1 : 0
            visible: emphasis > 0
            Behavior on emphasis {
                NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
            }
        }
    }

    AmSlider {
        id: progress
        x: root.fgOffset + root.pad
        y: root.fgOffset + root.sliderY
        width: root.contentWidth
        height: root.sliderHeight
        thickness: root.railThickness
        activeThickness: root.railActiveThickness
        stretchDistance: root.railStretch
        interactive: root.media ? root.media.canSeek : false
        value: root.songLength > 0 ? root.media.songPosition / root.songLength : 0
        onCommitted: (value) => root.media.setPosition(value * root.songLength)

        Behavior on y {
            enabled: root.morphing
            NumberAnimation { duration: 560; easing.type: Easing.Bezier; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
        }
    }

    Item {
        id: timesRow
        x: root.fgOffset + root.pad
        y: progress.y + root.sliderHeight + root.timesGap
        width: root.contentWidth
        height: Math.max(elapsedLabel.implicitHeight, losslessBadge.height)

        AmLabel {
            id: elapsedLabel
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            font: root.timeFont
            text: root.formatTime(root.shownPosition)
        }

        Item {
            id: losslessBadge

            // Stays up across lossless -> lossless song changes. Appearing,
            // icon + label rise out of blur (animate-text "focus-blur-resolve")
            // while the pill wipes in upward, blurred, alongside them; leaving,
            // both carry on upward and out.
            readonly property bool wanted: root.media ? root.media.lossless : false
            property bool shown: false
            // Animated: the pill's wipe (0 = not yet in from below, 1 = whole,
            // 2 = gone out the top) and blur, and the icon + label reveal.
            property real wipe: 0
            property real fillBlur: 0
            property real inkOpacity: 0
            property real inkY: 0
            property real inkBlur: 0
            property real inkScale: 1

            visible: (wipe > 0 && wipe < 2) || inkOpacity > 0

            function show() {
                if (shown)
                    return
                shown = true
                badgeExit.stop()
                if (inkOpacity === 0) {
                    wipe = 0
                    fillBlur = 1
                    inkY = Math.round(6 * root.pt)
                    inkBlur = 1
                    inkScale = 1.01
                }
                badgeEnter.restart()
            }

            function hide() {
                if (!shown)
                    return
                shown = false
                badgeEnter.stop()
                badgeExit.restart()
            }

            onWantedChanged: wanted ? show() : hide()
            Component.onCompleted: {
                if (wanted) {           // already lossless on load: no flourish
                    shown = true
                    wipe = 1
                    inkOpacity = 1
                }
            }

            ParallelAnimation {
                id: badgeEnter
                NumberAnimation {
                    target: losslessBadge; property: "wipe"; to: 1; duration: 760
                    easing.type: Easing.Bezier; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1]
                }
                // Gentler than the label's curve, so the pill stays soft
                // through the wipe instead of sharpening at its start.
                NumberAnimation {
                    target: losslessBadge; property: "fillBlur"; to: 0; duration: 760
                    easing.type: Easing.OutQuad
                }
                NumberAnimation {
                    target: losslessBadge; property: "inkOpacity"; to: 1; duration: 760
                    easing.type: Easing.Bezier; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1]
                }
                NumberAnimation {
                    target: losslessBadge; property: "inkY"; to: 0; duration: 760
                    easing.type: Easing.Bezier; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1]
                }
                NumberAnimation {
                    target: losslessBadge; property: "inkBlur"; to: 0; duration: 760
                    easing.type: Easing.Bezier; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1]
                }
                NumberAnimation {
                    target: losslessBadge; property: "inkScale"; to: 1; duration: 760
                    easing.type: Easing.Bezier; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1]
                }
            }

            // Spec exit motion, but eased out: its ease-in curve barely moves
            // for the first half, which reads as lag on a song change.
            ParallelAnimation {
                id: badgeExit
                NumberAnimation {
                    target: losslessBadge; property: "wipe"; to: 2; duration: 520
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: losslessBadge; property: "fillBlur"; to: 1; duration: 520
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: losslessBadge; property: "inkOpacity"; to: 0; duration: 520
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: losslessBadge; property: "inkY"; to: -Math.round(4 * root.pt); duration: 520
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: losslessBadge; property: "inkBlur"; to: 0.7; duration: 520
                    easing.type: Easing.OutCubic
                }
            }

            width: root.snapLength(badgeRow.implicitWidth + Math.round(14 * root.pt))
            height: root.snapLength(Math.round(20 * root.pt))
            // Centred, then snapped to device pixels so all four rounded
            // corners antialias alike.
            x: root.snapX(timesRow.x + (timesRow.width - width) / 2) - timesRow.x
            y: root.snapY(timesRow.y + (timesRow.height - height) / 2) - timesRow.y

            // Blur + wipe pass only while revealing or leaving. Wiped first,
            // then blurred as a whole: blurring a flat pill only shows at its
            // edges, so the blur has to soften the wipe edge and spill past
            // the pill rather than be masked off with it.
            Item {
                anchors.fill: parent
                layer.enabled: badgeEnter.running || badgeExit.running
                layer.effect: MultiEffect {
                    blurEnabled: true
                    blurMax: Math.round(24 * root.pt)
                    blur: losslessBadge.fillBlur
                }

                Item {
                    anchors.fill: parent
                    layer.enabled: badgeEnter.running || badgeExit.running
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: badgeWipe
                    }

                    AmVibrant {
                        id: badgeFill
                        anchors.fill: parent
                        level: "secondary"
                        emphasis: 0.3

                        Rectangle {
                            anchors.fill: parent
                            radius: Math.round(4 * root.pt)
                            color: badgeFill.ink
                        }
                    }
                }
            }

            // Soft-edged band sliding up through the pill: in from below on
            // entry, on up and out of the top on exit.
            Item {
                id: badgeWipe
                anchors.fill: parent
                visible: false
                layer.enabled: true

                Rectangle {
                    id: band
                    readonly property real edge: Math.round(parent.height * 0.6)
                    width: parent.width
                    height: parent.height + 2 * edge
                    y: parent.height - losslessBadge.wipe * (parent.height + edge)
                    gradient: Gradient {
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: band.edge / band.height; color: "white" }
                        GradientStop { position: 1 - band.edge / band.height; color: "white" }
                        GradientStop { position: 1; color: "transparent" }
                    }
                }
            }

            Row {
                id: badgeRow
                anchors.centerIn: parent
                spacing: Math.round(4 * root.pt)
                opacity: losslessBadge.inkOpacity
                scale: losslessBadge.inkScale
                transform: Translate { y: losslessBadge.inkY }

                // Blur pass only while revealing or leaving.
                layer.enabled: badgeEnter.running || badgeExit.running
                layer.effect: MultiEffect {
                    blurEnabled: true
                    blurMax: Math.round(12 * root.pt)
                    blur: losslessBadge.inkBlur
                }

                AmVibrant {
                    id: badgeGlyph
                    anchors.verticalCenter: parent.verticalCenter
                    level: "secondary"
                    height: Math.round(10 * root.pt)
                    width: Math.round(height * 108 / 64.8)

                    Image {
                        anchors.fill: parent
                        source: Qt.resolvedUrl("assets/am_lossless_glyph.svg")
                        sourceSize: Qt.size(Math.ceil(width * badgeGlyph.supersample),
                                            Math.ceil(height * badgeGlyph.supersample))
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                        opacity: badgeGlyph.inkOpacity
                    }
                }

                AmLabel {
                    anchors.verticalCenter: parent.verticalCenter
                    font: root.badgeFont
                    text: i18n("Lossless")
                }
            }
        }

        AmLabel {
            id: remainingLabel
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            font: root.timeFont
            // U+2212 minus, as Apple sets it.
            text: "−" + root.formatTime(
                      Math.floor(root.songLength / 1000000) * 1000000
                      - Math.floor(root.shownPosition / 1000000) * 1000000)
        }
    }

    // Transport
    Item {
        id: transport
        x: root.fgOffset + root.pad
        y: root.fgOffset + root.transportCenterY - height / 2
        width: root.contentWidth
        height: root.buttonSize

        Behavior on y {
            enabled: root.morphing
            NumberAnimation { duration: 560; easing.type: Easing.Bezier; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
        }

        // Reference: skip buttons centred at +-29% of the content width.
        readonly property real sideOffset: Math.round(width * 0.293)

        AmButton {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: -transport.sideOffset
            width: root.buttonSize
            height: root.buttonSize
            source: Qt.resolvedUrl("assets/am_backward.svg")
            iconHeight: root.skipIconHeight
            iconWidth: Math.round(iconHeight * 62 / 36)
            active: root.media ? root.media.canGoPrevious : false
            nudge: -5 * root.pt
            onClicked: root.previousRequested()
        }

        AmButton {
            anchors.centerIn: parent
            width: root.buttonSize
            height: root.buttonSize
            source: root.playing ? Qt.resolvedUrl("assets/am_pause.svg")
                                 : Qt.resolvedUrl("assets/am_play.svg")
            iconHeight: root.playIconHeight
            iconWidth: Math.round(iconHeight * 36 / 40)
            active: root.media ? (root.playing ? root.media.canPause : root.media.canPlay) : false
            onClicked: root.media.playPause()
        }

        AmButton {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: transport.sideOffset
            width: root.buttonSize
            height: root.buttonSize
            source: Qt.resolvedUrl("assets/am_forward.svg")
            iconHeight: root.skipIconHeight
            iconWidth: Math.round(iconHeight * 62 / 36)
            active: root.media ? root.media.canGoNext : false
            nudge: 5 * root.pt
            onClicked: root.nextRequested()
        }
    }

    // Volume
    RowLayout {
        id: volumeRow
        x: root.fgOffset + root.pad
        y: root.fgOffset + root.volumeCenterY - height / 2
        width: root.contentWidth
        spacing: Math.round(12 * root.pt)

        Behavior on y {
            enabled: root.morphing
            NumberAnimation { duration: 560; easing.type: Easing.Bezier; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] }
        }

        function setVolume(value) {
            root.media.setVolume(Math.max(0, Math.min(1, value)))
        }

        // Step buttons bounce the rail when the step is blocked by a limit.
        function step(delta) {
            const current = root.media ? root.media.volume : 0
            if (delta > 0 && current >= 0.999)
                volumeSlider.bounce(1)
            else if (delta < 0 && current <= 0.001)
                volumeSlider.bounce(-1)
            else
                setVolume(current + delta)
        }

        AmButton {
            Layout.preferredWidth: iconWidth + Math.round(4 * root.pt)
            Layout.preferredHeight: root.sliderHeight
            level: "secondary"
            source: Qt.resolvedUrl("assets/am_speaker.svg")
            iconHeight: Math.round(20 * root.pt)
            iconWidth: iconHeight
            onClicked: volumeRow.step(-0.1)
        }

        AmSlider {
            id: volumeSlider
            Layout.fillWidth: true
            Layout.preferredHeight: root.sliderHeight
            thickness: root.railThickness
            activeThickness: root.railActiveThickness
            stretchDistance: root.railStretch
            value: root.media ? root.media.volume : 0
            onMoved: (value) => volumeRow.setVolume(value)
            onCommitted: (value) => volumeRow.setVolume(value)
            onWheelStep: (steps) => volumeRow.setVolume(root.media.volume + steps * 0.05)
        }

        AmButton {
            Layout.preferredWidth: iconWidth + Math.round(4 * root.pt)
            Layout.preferredHeight: root.sliderHeight
            level: "secondary"
            source: Qt.resolvedUrl("assets/am_speaker_wave.svg")
            iconHeight: Math.round(20 * root.pt)
            iconWidth: iconHeight
            onClicked: volumeRow.step(0.1)
        }
    }
}
