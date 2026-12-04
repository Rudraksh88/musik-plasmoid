import QtQuick 2.15
import QtQuick.Layouts 1.15
import Qt5Compat.GraphicalEffects
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris
import QtWebEngine 1.15
import QtQuick.Effects
// import "./lib/audioMotion-analyzer.js" as AudioMotion

PlasmoidItem {
    id: widget

    Plasmoid.status: PlasmaCore.Types.HiddenStatus
    Plasmoid.constraintHints: Plasmoid.CanFillArea

    Layout.fillHeight: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
    Layout.fillWidth: Plasmoid.formFactor === PlasmaCore.Types.Vertical

    // Disable unnecesary tooltip
    toolTipMainText: ""
    toolTipSubText: ""

    // Pin: keep popup open while it loses focus (e.g. tuning settings)
    hideOnWindowDeactivate: !plasmoid.configuration.pin

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Keep Open")
            icon.name: "window-pin"
            priority: PlasmaCore.Action.LowPriority
            checkable: true
            checked: plasmoid.configuration.pin
            onTriggered: checked => plasmoid.configuration.pin = checked
        }
    ]

    // property color dominantColor: "#A8FFFFFF"  // Default color
    property color dominantColor: plasmoid.configuration.useCustomColor ? plasmoid.configuration.accentColor : "#A8FFFFFF"
    property color defaultActiveColor: "white"
    // Apple Music full-art backdrop, sampled from the art's bottom band.
    readonly property color defaultArtBackdropColor: "#2c2c2e"
    property color artBackdropColor: defaultArtBackdropColor
    // Six art colours for the dynamic full-art backdrop (getArtPalette).
    property var artBackdropPalette: []
    readonly property bool appleMusicStyle: plasmoid.configuration.appleMusicStyle
    property color defaultForegroundColor: Qt.rgba(1, 1, 1, 0.65)

    // Direction for the full-player song-change text reveal:
    // +1 previous (glide left), -1 next (glide right), 0 neutral blur+fade.
    property int textSwapDir: 0

    readonly property font textFont: {
        return plasmoid.configuration.useCustomFont ? plasmoid.configuration.customFont : Kirigami.Theme.defaultFont
    }
    readonly property font boldTextFont: Qt.font(Object.assign({}, textFont, {weight: Font.Bold}))

    Player {
        id: player
        sourceName: plasmoid.configuration.sources[plasmoid.configuration.sourceIndex]
        onReadyChanged: {
            Plasmoid.status = player.ready ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus
            console.debug(`Player ready changed: ${player.ready} -> plasmoid status changed: ${Plasmoid.status}`)
        }

        // Add this property to track when configuration changes
        property bool updatingFromPlayer: false

        // Update your component to listen to source changes
        onSourceNameChanged: {
            if (!updatingFromPlayer) return;

            // Find the index of the new source in the configuration
            const sourceIndex = plasmoid.configuration.sources.indexOf(sourceName);
            if (sourceIndex >= 0) {
                console.log(`Updating configuration to source: ${sourceName} (index: ${sourceIndex})`);
                plasmoid.configuration.sourceIndex = sourceIndex;
            } else if (sourceName !== "any") {
                // If the source isn't in our configuration yet, add it
                console.log(`Adding new source to configuration: ${sourceName}`);
                let newSources = [...plasmoid.configuration.sources];
                newSources.push(sourceName);
                plasmoid.configuration.sources = newSources;
                plasmoid.configuration.sourceIndex = newSources.length - 1;
            }

            updatingFromPlayer = false;
        }
    }

    // To handle resuming from suspend, add this:
    Connections {
        target: QtQuick.Window.window
        function onVisibleChanged() {
            if (QtQuick.Window.window.visible) {
                console.log("Window became visible, checking for active sources");
                player.updatingFromPlayer = true;
                player.selectActiveSource();
            }
        }
    }

    // Add this to handle manual source selection from the configuration
    Connections {
        target: plasmoid.configuration
        function onSourceIndexChanged() {
            if (player.updatingFromPlayer) return;

            const newSource = plasmoid.configuration.sources[plasmoid.configuration.sourceIndex];
            console.log(`Configuration source changed to: ${newSource}`);
            player.sourceName = newSource;
        }
    }

    Mpris.Mpris2Model {
        id: mpris2Source
        readonly property string sourceName: mpris2Source.currentPlayer.identity.toLowerCase()
    }

    QtObject {
        id: iconSources
        readonly property string shuffleOn:    Qt.resolvedUrl("assets/shuffle_on.svg")
        readonly property string shuffleOff:   Qt.resolvedUrl("assets/shuffle_off.svg")
        readonly property string repeatTrack:  Qt.resolvedUrl("assets/repeat_track.svg")
        readonly property string repeatAll:    Qt.resolvedUrl("assets/repeat_all.svg")
        readonly property string repeatOff:    Qt.resolvedUrl("assets/repeat_off.svg")
        readonly property string play:         Qt.resolvedUrl("assets/play.svg")
        readonly property string pause:        Qt.resolvedUrl("assets/pause.svg")
        readonly property string prev:         Qt.resolvedUrl("assets/prev_track.svg")
        readonly property string next:         Qt.resolvedUrl("assets/next_track.svg")
        readonly property string compactPrev:  Qt.resolvedUrl("assets/compact_prev.svg")
        readonly property string compactNext:  Qt.resolvedUrl("assets/compact_next.svg")
        readonly property string compactPlay:  Qt.resolvedUrl("assets/compact_play.svg")
        readonly property string compactPause: Qt.resolvedUrl("assets/compact_pause.svg")
    }

    // Mini Player font properties
    readonly property font miniPlayerSongNameFont: {
        if (plasmoid.configuration.miniPlayerSongNameUseCustomFont) {
            let font = plasmoid.configuration.miniPlayerSongNameFont
            font.letterSpacing = plasmoid.configuration.miniPlayerSongNameSpacing
            font.capitalization = plasmoid.configuration.miniPlayerSongNameCapitalize ?
                                Font.AllUppercase : Font.MixedCase
            return font
        }
        return Kirigami.Theme.defaultFont
    }

    readonly property font miniPlayerArtistNameFont: {
        if (plasmoid.configuration.miniPlayerArtistNameUseCustomFont) {
            let font = plasmoid.configuration.miniPlayerArtistNameFont
            font.letterSpacing = plasmoid.configuration.miniPlayerArtistNameSpacing
            font.capitalization = plasmoid.configuration.miniPlayerArtistNameCapitalize ?
                                Font.AllUppercase : Font.MixedCase
            return font
        }
        return Kirigami.Theme.defaultFont
    }

    readonly property font fullPlayerSongNameFont: {
        if (plasmoid.configuration.fullPlayerSongNameUseCustomFont) {
            const configuredFont = plasmoid.configuration.fullPlayerSongNameFont
            const fontProperties = {
                family: configuredFont.family,
                letterSpacing: plasmoid.configuration.fullPlayerSongNameSpacing,
                capitalization: plasmoid.configuration.fullPlayerSongNameCapitalize
                                ? Font.AllUppercase : Font.MixedCase,
                underline: configuredFont.underline,
                strikeout: configuredFont.strikeout,
                kerning: configuredFont.kerning
            }

            // Rebuild the QFont request after configuration deserialization.
            // Variable-font named instances are selected by styleName; mixing
            // that with weight/italic matching can make Qt choose a fallback
            // face after plasmashell starts in a fresh process.
            if (configuredFont.styleName) {
                fontProperties.styleName = configuredFont.styleName
            } else {
                fontProperties.weight = configuredFont.weight
                fontProperties.italic = configuredFont.italic
            }

            if (configuredFont.pixelSize > 0) {
                fontProperties.pixelSize = configuredFont.pixelSize
            } else {
                fontProperties.pointSize = configuredFont.pointSize
            }

            return Qt.font(fontProperties)
        }
        // return Kirigami.Theme.defaultFont
        return Qt.font({
            family: Kirigami.Theme.defaultFont.family,
            pointSize: 18,
            weight: Font.Bold
        })
    }

    readonly property font fullPlayerArtistNameFont: {
        if (plasmoid.configuration.fullPlayerArtistNameUseCustomFont) {
            let font = plasmoid.configuration.fullPlayerArtistNameFont
            font.letterSpacing = plasmoid.configuration.fullPlayerArtistNameSpacing
            font.capitalization = plasmoid.configuration.fullPlayerArtistNameCapitalize ?
                                Font.AllUppercase : Font.MixedCase
            return font
        }

        return Qt.font({
            family: Kirigami.Theme.defaultFont.family,
            pointSize: 10,
            capitalization: Font.AllUppercase,
            letterSpacing: 1,
            weight: Font.Bold
        })
    }

    readonly property font timerFont: {
        if (plasmoid.configuration.timerUseCustomFont) {
            let font = plasmoid.configuration.timerFont
            font.letterSpacing = plasmoid.configuration.timerSpacing
            font.capitalization = plasmoid.configuration.timerCapitalize ?
                                Font.AllUppercase : Font.MixedCase
            return font
        }
        return Kirigami.Theme.defaultFont
    }

    compactRepresentation: Item {
        id: compact

        // Layout.preferredWidth: row.implicitWidth + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: row.implicitWidth + miniPlayerLeftMargin + miniPlayerRightMargin
        Layout.fillHeight: true

        readonly property real controlsSize: Math.min(height, Kirigami.Units.iconSizes.medium)
        readonly property real miniButtonScale: Math.max(0.6, Math.min(1.4, plasmoid.configuration.miniPlayerMediaButtonScale || 1.0))
        readonly property real miniButtonBaseSize: Math.min(Math.max(1, widget.height - 7), Math.max(1, Kirigami.Units.iconSizes.medium - 7)) - 3
        readonly property real miniButtonSize: Math.max(1, Math.round(miniButtonBaseSize * miniButtonScale))
        readonly property int miniPlayerLeftMargin: Math.max(0, plasmoid.configuration.miniPlayerLeftMargin)
        readonly property int miniPlayerRightMargin: Math.max(0, plasmoid.configuration.miniPlayerRightMargin)
        readonly property int miniPlayerIconTextSpacing: Math.max(0, plasmoid.configuration.miniPlayerIconTextSpacing)
        readonly property int miniPlayerTextControlsSpacing: Math.max(0, plasmoid.configuration.miniPlayerTextControlsSpacing)
        readonly property real sourceIconVerticalOffset: plasmoid.configuration.miniPlayerSourceIconVerticalOffset || 0
        readonly property real textVerticalOffset: plasmoid.configuration.miniPlayerTextVerticalOffset || 0
        readonly property real mediaControlsVerticalOffset: plasmoid.configuration.miniPlayerMediaControlsVerticalOffset || 0
        readonly property bool hasTrackMetadata: player.title.length > 0 || player.artists.length > 0
        readonly property bool mediaControlsHovered: mouseArea.containsMouse || widget.expanded
                                                   || btnPrev.hovered || btnPlay.hovered || btnNext.hovered
        readonly property bool mediaControlsExpanded: plasmoid.configuration.commandsInPanel
                                                      && (mediaControlsHovered
                                                          || (hasTrackMetadata && !plasmoid.configuration.miniPlayerControlsOnHover))
        readonly property bool playControlVisible: plasmoid.configuration.commandsInPanel
                                                   && (hasTrackMetadata || mediaControlsHovered)
        property real sideControlsWidth: mediaControlsExpanded ? compact.miniButtonSize : 0
        property real playControlWidth: playControlVisible ? compact.miniButtonSize : 0
        readonly property real mediaControlsWidth: playControlWidth + sideControlsWidth * 2
        readonly property real mediaControlsSlotWidth: mediaControlsWidth
                                                       + miniPlayerTextControlsSpacing
                                                         * playControlWidth / compact.miniButtonSize

        Behavior on sideControlsWidth {
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        Behavior on playControlWidth {
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        MouseArea {
            // Use this area for all mouse interactions
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                widget.expanded = !widget.expanded;
            }
        }

        Rectangle {
            id: hoverBackground
            color: '#08FFFFFF' // 3% alpha white // or dominantColor if specified in the config
            radius: 3
            width: parent.width
            height: Math.max(0, widget.height - 7)
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            visible: plasmoid.configuration.showHoverBackground

            // Buttons have their own hover-enabled MouseAreas, which steal the
            // hover event from the compact mouseArea above. Fold their hover
            // state back in so the big background stays lit when the cursor
            // enters directly onto a control.
            opacity: mouseArea.containsMouse || widget.expanded
                     || btnPrev.hovered || btnPlay.hovered || btnNext.hovered ? 1.0 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                }
            }

            layer.enabled: true
            layer.effect: MultiEffect {
                brightness: 0.8
                contrast: 1.6
                saturation: 1.0
            }

            /* Note
             * The color and fx values here are chosen out of experimentation with various combinations
             * And these values blend the background color nicely (taking a hint of the color while still being white),
             * with the surface underneath, without being very intrusive.

             * color: '#08FFFFFF' alpha based white (just for a subtle white overlay)
             * fx: brightness: 0.8, contrast: 1.6, saturation: 1.0 lower values for performance
             * opacity: 1.0 (hovered) so that it doesn't affect the fx values
            */
        }


        // Rectangle {
        //     id: hoverBackground
        //     color: '#4dFFFFFF' // 5% alpha white // or dominantColor if specified in the config
        //     radius: 3
        //     anchors.fill: parent
        //     // anchors.topMargin: -2.3
        //     // anchors.bottomMargin: -2.3

        //     // Add negative margins to make the background slightly larger than the content (instead of using padding)
        //     // Use this as some percentage of the widget's height (so that it scales with the widget)
        //     anchors.topMargin: -widget.height * 0.12
        //     anchors.bottomMargin: -widget.height * 0.12

        //     opacity: mouseArea.containsMouse || widget.expanded ? 0.3 : 0

        //     Behavior on opacity {
        //         NumberAnimation {
        //             duration: 200
        //         }
        //     }

        //     // layer.enabled: true
        //     // layer.effect: MultiEffect {
        //     //     brightness: 16.0
        //     //     contrast: 3.0
        //     //     saturation: 1.0
        //     // }

        //     /* Note
        //      * The values here are chosen out of experimentation with various combinations
        //      * And these values blend the background color nicely (taking a hint of the color while still being white),
        //      * with the surface underneath, without being very intrusive.
        //     */
        // }

        RowLayout {
            id: row
            spacing: 0
            implicitWidth: row.implicitWidth //+ Kirigami.Units.largeSpacing

            anchors.fill: parent
            anchors.leftMargin: compact.miniPlayerLeftMargin
            anchors.rightMargin: compact.miniPlayerRightMargin

            PanelIcon {
                size: compact.controlsSize
                appIconSize: plasmoid.configuration.useCustomPanelAppIconSize ? plasmoid.configuration.panelAppIconSize : widget.height
                icon: plasmoid.configuration.panelIcon
                imageUrl: player.artUrl
                imageRadius: plasmoid.configuration.albumCoverRadius
                type: plasmoid.configuration.useAlbumCoverAsPanelIcon ? "image": "icon"
                Layout.rightMargin: 0
                hoveredOnPlasmoid: mouseArea.containsMouse
                transform: Translate { y: compact.sourceIconVerticalOffset }
            }

            // Separate Title and Artist
            SongSwapText {
                visible: plasmoid.configuration.separateText
                Layout.alignment: Qt.AlignVCenter

                // Add some spacing to the left
                Layout.leftMargin: compact.hasTrackMetadata ? compact.miniPlayerIconTextSpacing : 0

                // Blur + scale + fade on song change (album-cover style) — the
                // horizontal glide reads as too much in the mini player.
                centerContent: false
                scaleIn: true
                blurStrength: 12
                trigger: player.title
                transform: Translate { y: compact.textVerticalOffset }

                ColumnLayout {
                    id: column
                    spacing: 0
                    // Size to content (not anchors.fill) so the SongSwapText
                    // wrapper can measure us without a binding loop.
                    width: implicitWidth
                    height: implicitHeight

                    // Algin
                    Layout.alignment: Qt.AlignVCenter

                    ScrollingText {
                        overflowBehaviour: plasmoid.configuration.textScrollingBehaviour
                        // font: Qt.font({
                        //     family: widget.boldTextFont.family,
                        //     weight: Font.Bold,
                        //     pixelSize: 12
                        // })
                        font: widget.miniPlayerSongNameFont

                        speed: plasmoid.configuration.textScrollingSpeed
                        maxWidth: plasmoid.configuration.maxSongWidthInPanel
                        text: player.title

                        // Align to the left
                        Layout.alignment: Qt.AlignLeft
                    }
                    ScrollingText {
                        overflowBehaviour: plasmoid.configuration.textScrollingBehaviour
                        // font: Qt.font({
                        //     family: widget.textFont.family,
                        //     pixelSize: 7
                        // })
                        font: widget.miniPlayerArtistNameFont
                        speed: plasmoid.configuration.textScrollingSpeed
                        maxWidth: plasmoid.configuration.maxSongWidthInPanel
                        text: player.artists

                        // Align to the left
                        Layout.alignment: Qt.AlignLeft
                    }
                }
            }

            SongSwapText {
                visible: !plasmoid.configuration.separateText
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: compact.hasTrackMetadata ? compact.miniPlayerIconTextSpacing : 0
                Layout.rightMargin: 0

                centerContent: false
                scaleIn: true
                blurStrength: 12
                trigger: player.title
                transform: Translate { y: compact.textVerticalOffset }

                ScrollingText {
                    overflowBehaviour: plasmoid.configuration.textScrollingBehaviour
                    speed: plasmoid.configuration.textScrollingSpeed
                    maxWidth: plasmoid.configuration.maxSongWidthInPanel
                    text: [player.artists, player.title].filter((x) => x).join(" - ")
                    // font: widget.textFont
                    font: widget.miniPlayerSongNameFont
                    // Align to the left
                    Layout.alignment: Qt.AlignLeft
                    hoveredOnPlasmoid: mouseArea.containsMouse
                    fullRepresentation: false
                }
            }


            // Move the tool buttons to a row grid layout
            Item {
                id: mediaControlsSlot
                Layout.alignment: Qt.AlignVCenter
                Layout.minimumWidth: compact.mediaControlsSlotWidth
                Layout.preferredWidth: compact.mediaControlsSlotWidth
                Layout.maximumWidth: compact.mediaControlsSlotWidth
                Layout.preferredHeight: compact.miniButtonSize
                clip: true
                enabled: plasmoid.configuration.commandsInPanel
                transform: Translate { y: compact.mediaControlsVerticalOffset }

                RowLayout {
                    id: mediaControls
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: compact.mediaControlsWidth
                    height: parent.height
                    spacing: 0 // Space between the buttons

                    MiniPlayerButton {
                        id: btnPrev
                        visible: plasmoid.configuration.commandsInPanel
                        clip: true
                        Layout.minimumWidth: compact.sideControlsWidth
                        Layout.preferredWidth: compact.sideControlsWidth
                        Layout.maximumWidth: compact.sideControlsWidth
                        opacity: compact.mediaControlsExpanded ? 1.0 : 0.0
                        active: player.canGoPrevious
                        size: compact.miniButtonSize
                        iconSource: iconSources.compactPrev
                        hoveredOnPlasmoid: mouseArea.containsMouse || widget.expanded
                                           || btnPrev.hovered || btnPlay.hovered || btnNext.hovered
                        onClicked: {
                            widget.textSwapDir = -1  // glide right
                            player.previous()
                        }

                        Behavior on opacity {
                            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                        }
                    }

                    MiniPlayerButton {
                        id: btnPlay
                        visible: plasmoid.configuration.commandsInPanel
                        clip: true
                        Layout.minimumWidth: compact.playControlWidth
                        Layout.preferredWidth: compact.playControlWidth
                        Layout.maximumWidth: compact.playControlWidth
                        opacity: compact.playControlVisible ? 1.0 : 0.0
                        active: player.playbackStatus === Mpris.PlaybackStatus.Playing ? player.canPause : player.canPlay
                        size: compact.miniButtonSize
                        iconSource: player.playbackStatus === Mpris.PlaybackStatus.Playing ? iconSources.compactPause : iconSources.compactPlay
                        hoveredOnPlasmoid: mouseArea.containsMouse || widget.expanded
                                           || btnPrev.hovered || btnPlay.hovered || btnNext.hovered
                        onClicked: player.playPause()

                        Behavior on opacity {
                            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                        }
                    }

                    MiniPlayerButton {
                        id: btnNext
                        visible: plasmoid.configuration.commandsInPanel
                        clip: true
                        Layout.minimumWidth: compact.sideControlsWidth
                        Layout.preferredWidth: compact.sideControlsWidth
                        Layout.maximumWidth: compact.sideControlsWidth
                        opacity: compact.mediaControlsExpanded ? 1.0 : 0.0
                        active: player.canGoNext
                        size: compact.miniButtonSize
                        iconSource: iconSources.compactNext
                        hoveredOnPlasmoid: mouseArea.containsMouse || widget.expanded
                                           || btnPrev.hovered || btnPlay.hovered || btnNext.hovered
                        onClicked: {
                            widget.textSwapDir = 1  // glide left
                            player.next()
                        }

                        Behavior on opacity {
                            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                        }
                    }
                }
            }
        }
    }


    // Linear sRGB to OKLCH conversion functions
    function linearize(value) {
        if (value <= 0.04045) {
            return value / 12.92;
        }
        return Math.pow((value + 0.055) / 1.055, 2.4);
    }

    function delinearize(value) {
        if (value <= 0.0031308) {
            return value * 12.92;
        }
        return 1.055 * Math.pow(value, 1/2.4) - 0.055;
    }

    function rgbToOKLCH(r, g, b) {
        // Convert to 0-1 range
        r /= 255;
        g /= 255;
        b /= 255;

        // Convert to linear RGB
        r = linearize(r);
        g = linearize(g);
        b = linearize(b);

        // Convert to OKLAB
        let l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b;
        let m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b;
        let s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b;

        l = Math.pow(l, 1/3);
        m = Math.pow(m, 1/3);
        s = Math.pow(s, 1/3);

        // Convert to OKLab
        let L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s;
        let a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s;
        let b_ = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s;

        // Convert to OKLCH
        let C = Math.sqrt(a * a + b_ * b_);
        let h = Math.atan2(b_, a) * 180 / Math.PI;
        if (h < 0) h += 360;

        return {
            l: L,        // Lightness (0 to 1)
            c: C,        // Chroma (0 to ~0.4)
            h: h         // Hue (0 to 360)
        };
    }

    function oklchToRGB(L, C, h) {
        // Convert hue to radians
        h = h * Math.PI / 180;

        // Convert OKLCH to OKLab
        let a = C * Math.cos(h);
        let b_ = C * Math.sin(h);

        // Convert to LMS
        let l = L + 0.3963377774 * a + 0.2158037573 * b_;
        let m = L - 0.1055613458 * a - 0.0638541728 * b_;
        let s = L - 0.0894841775 * a - 1.2914855480 * b_;

        l = l * l * l;
        m = m * m * m;
        s = s * s * s;

        // Convert to linear RGB
        let r = +4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s;
        let g = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s;
        let b = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s;

        // Delinearize and convert to 0-255 range
        r = delinearize(r) * 255;
        g = delinearize(g) * 255;
        b = delinearize(b) * 255;

        // Clamp values
        r = Math.max(0, Math.min(255, Math.round(r)));
        g = Math.max(0, Math.min(255, Math.round(g)));
        b = Math.max(0, Math.min(255, Math.round(b)));

        return [r, g, b];
    }

    function isEffectivelyGray(oklch) {
        const chromaThreshold = 0.03;
        return oklch.c <= chromaThreshold;
    }

    function rgbToHsl(r, g, b) {
        r /= 255;
        g /= 255;
        b /= 255;

        const max = Math.max(r, g, b);
        const min = Math.min(r, g, b);
        const chroma = max - min;

        let h = 0;
        if (chroma !== 0) {
            if (max === r) {
                h = ((g - b) / chroma) % 6;
            } else if (max === g) {
                h = ((b - r) / chroma) + 2;
            } else {
                h = ((r - g) / chroma) + 4;
            }
        }

        h = Math.round(h * 60);
        if (h < 0) h += 360;

        const l = (max + min) / 2;
        const s = chroma === 0 ? 0 : chroma / (1 - Math.abs(2 * l - 1));

        return [h, s, l];
    }

    function hslToRgb(h, s, l) {
        const chroma = (1 - Math.abs(2 * l - 1)) * s;
        const h_ = h / 60;
        const x = chroma * (1 - Math.abs(h_ % 2 - 1));
        const m = l - chroma / 2;

        let r = 0, g = 0, b = 0;
        if (h_ >= 0 && h_ < 1) {
            r = chroma;
            g = x;
        } else if (h_ >= 1 && h_ < 2) {
            r = x;
            g = chroma;
        } else if (h_ >= 2 && h_ < 3) {
            g = chroma;
            b = x;
        } else if (h_ >= 3 && h_ < 4) {
            g = x;
            b = chroma;
        } else if (h_ >= 4 && h_ < 5) {
            r = x;
            b = chroma;
        } else {
            r = chroma;
            b = x;
        }

        r = (r + m) * 255;
        g = (g + m) * 255;
        b = (b + m) * 255;

        return [r, g, b];
    }

    // K-means implementation for color clustering
    function kMeansColors(pixels, k = 5, maxIterations = 10) {
        // Initialize centroids randomly from the pixel data
        let centroids = [];
        let pixelCount = pixels.length / 4;
        for (let i = 0; i < k; i++) {
            let randomIndex = Math.floor(Math.random() * pixelCount) * 4;
            centroids.push([
                pixels[randomIndex],
                pixels[randomIndex + 1],
                pixels[randomIndex + 2]
            ]);
        }

        // Main k-means loop
        let clusters = new Array(pixelCount);
        let iterations = 0;
        let changed = true;

        while (changed && iterations < maxIterations) {
            changed = false;
            // Assign pixels to nearest centroid
            for (let i = 0; i < pixelCount; i++) {
                if (pixels[i * 4 + 3] < 125) continue; // Skip transparent pixels

                let minDistance = Infinity;
                let clusterIndex = 0;

                for (let j = 0; j < k; j++) {
                    let distance = colorDistance(
                        [pixels[i * 4], pixels[i * 4 + 1], pixels[i * 4 + 2]],
                        centroids[j]
                    );
                    if (distance < minDistance) {
                        minDistance = distance;
                        clusterIndex = j;
                    }
                }

                if (clusters[i] !== clusterIndex) {
                    changed = true;
                    clusters[i] = clusterIndex;
                }
            }

            // Update centroids
            let sums = Array(k).fill().map(() => [0, 0, 0]);
            let counts = Array(k).fill(0);

            for (let i = 0; i < pixelCount; i++) {
                if (pixels[i * 4 + 3] < 125) continue;
                let cluster = clusters[i];
                sums[cluster][0] += pixels[i * 4];
                sums[cluster][1] += pixels[i * 4 + 1];
                sums[cluster][2] += pixels[i * 4 + 2];
                counts[cluster]++;
            }

            for (let i = 0; i < k; i++) {
                if (counts[i] > 0) {
                    centroids[i] = [
                        Math.round(sums[i][0] / counts[i]),
                        Math.round(sums[i][1] / counts[i]),
                        Math.round(sums[i][2] / counts[i])
                    ];
                }
            }

            iterations++;
        }

        // Return centroids and their counts
        let clusterSizes = Array(k).fill(0);
        for (let i = 0; i < pixelCount; i++) {
            if (clusters[i] !== undefined) {
                clusterSizes[clusters[i]]++;
            }
        }

        return {
            centroids: centroids,
            sizes: clusterSizes
        };
    }

    // Color distance function using weighted RGB
    function colorDistance(color1, color2) {
        const rWeight = 0.299;
        const gWeight = 0.587;
        const bWeight = 0.114;

        return Math.sqrt(
            rWeight * Math.pow(color1[0] - color2[0], 2) +
            gWeight * Math.pow(color1[1] - color2[1], 2) +
            bWeight * Math.pow(color1[2] - color2[2], 2)
        );
    }

    // Median cut implementation for color quantization
    function medianCut(pixels, depth = 2) {
        if (depth === 0 || pixels.length === 0) {
            let r = 0, g = 0, b = 0, count = 0;
            for (let i = 0; i < pixels.length; i += 4) {
                if (pixels[i + 3] < 125) continue;
                r += pixels[i];
                g += pixels[i + 1];
                b += pixels[i + 2];
                count++;
            }
            if (count === 0) return null;
            return {
                color: [
                    Math.round(r / count),
                    Math.round(g / count),
                    Math.round(b / count)
                ],
                count: count
            };
        }

        let rMin = 255, rMax = 0, gMin = 255, gMax = 0, bMin = 255, bMax = 0;
        for (let i = 0; i < pixels.length; i += 4) {
            if (pixels[i + 3] < 125) continue;
            rMin = Math.min(rMin, pixels[i]);
            rMax = Math.max(rMax, pixels[i]);
            gMin = Math.min(gMin, pixels[i + 1]);
            gMax = Math.max(gMax, pixels[i + 1]);
            bMin = Math.min(bMin, pixels[i + 2]);
            bMax = Math.max(bMax, pixels[i + 2]);
        }

        let rRange = rMax - rMin;
        let gRange = gMax - gMin;
        let bRange = bMax - bMin;

        let maxRange = Math.max(rRange, gRange, bRange);
        let channel = maxRange === rRange ? 0 : maxRange === gRange ? 1 : 2;

        let sortedPixels = [];
        for (let i = 0; i < pixels.length; i += 4) {
            if (pixels[i + 3] < 125) continue;
            sortedPixels.push([
                pixels[i],
                pixels[i + 1],
                pixels[i + 2],
                pixels[i + 3],
                pixels[i + channel]
            ]);
        }
        sortedPixels.sort((a, b) => a[4] - b[4]);

        let median = Math.floor(sortedPixels.length / 2);
        let left = new Uint8Array(median * 4);
        let right = new Uint8Array((sortedPixels.length - median) * 4);

        for (let i = 0; i < median; i++) {
            left[i * 4] = sortedPixels[i][0];
            left[i * 4 + 1] = sortedPixels[i][1];
            left[i * 4 + 2] = sortedPixels[i][2];
            left[i * 4 + 3] = sortedPixels[i][3];
        }

        for (let i = 0; i < sortedPixels.length - median; i++) {
            right[i * 4] = sortedPixels[i + median][0];
            right[i * 4 + 1] = sortedPixels[i + median][1];
            right[i * 4 + 2] = sortedPixels[i + median][2];
            right[i * 4 + 3] = sortedPixels[i + median][3];
        }

        return [
            medianCut(left, depth - 1),
            medianCut(right, depth - 1)
        ].filter(x => x !== null);
    }

    function getDominantColor(imageData) {
        const downsampleFactor = 4;
        const data = imageData.data;
        const sampledData = new Uint8Array(Math.ceil(data.length / downsampleFactor));

        for (let i = 0, j = 0; i < data.length; i += 4 * downsampleFactor, j += 4) {
            sampledData[j] = data[i];
            sampledData[j + 1] = data[i + 1];
            sampledData[j + 2] = data[i + 2];
            sampledData[j + 3] = data[i + 3];
        }

        const palette = medianCut(sampledData, 3);

        // Track both dominant and vibrant colors
        let bestColor = null;
        let bestScore = -1;
        let mostVibrantColor = null;
        let highestChroma = -1;

        function isColorTooHarsh(r, g, b) {
            // Check for extremely saturated reds
            if (r > 230 && g < 100 && b < 100) return true;

            const maxChannel = Math.max(r, g, b);
            const minChannel = Math.min(r, g, b);
            const midChannel = r + g + b - maxChannel - minChannel;

            // If the difference between max and mid channels is too high
            if (maxChannel - midChannel > 150) return true;

            // If one channel is extremely high and others are very low
            if (maxChannel > 240 && midChannel < 100) return true;

            return false;
        }

        function getColorScore(oklch, size) {
            const isRed = (oklch.h >= 20 && oklch.h <= 40);
            const maxChromaForHue = isRed ? 0.25 : 0.3;

            // Base score components
            const chromaScore = Math.pow(oklch.c / maxChromaForHue, 1.2);
            const lightnessScore = 1 - Math.abs(0.65 - oklch.l);
            const sizeScore = Math.log(size + 1) / Math.log(1000); // Logarithmic scaling for size

            // Bonus for colors that are saturated but not harsh
            const sweetSpotChroma = isRed ? 0.18 : 0.22;
            const chromaBonus = oklch.c >= sweetSpotChroma ? 1.32 : 1.0;

            return sizeScore * chromaScore * lightnessScore * chromaBonus;
        }

        const processPalette = (colors) => {
            if (!Array.isArray(colors)) {
                const color = colors.color;
                const size = colors.count;

                // Skip obviously harsh colors
                if (isColorTooHarsh(color[0], color[1], color[2])) return;

                const oklch = rgbToOKLCH(color[0], color[1], color[2]);

                // Basic viability checks
                if (oklch.l < 0.2 || oklch.l > 0.85) return;

                const isRed = (oklch.h >= 20 && oklch.h <= 40);
                const maxChromaForHue = isRed ? 0.25 : 0.3;

                // Track the most vibrant color that's not too harsh
                if (oklch.c > highestChroma && oklch.c <= maxChromaForHue) {
                    mostVibrantColor = {
                        color: color,
                        oklch: oklch,
                        size: size
                    };
                    highestChroma = oklch.c;
                }

                // Calculate score for dominant color selection
                const score = getColorScore(oklch, size);

                if (score > bestScore) {
                    bestScore = score;
                    bestColor = {
                        color: color,
                        oklch: oklch,
                        size: size
                    };
                }
            } else {
                colors.forEach(processPalette);
            }
        };

        processPalette(palette);

        if (!bestColor && !mostVibrantColor) {
            return [255, 255, 255];
        }

        // Smart color selection
        let finalColor;
        if (bestColor && mostVibrantColor) {
            // If the most vibrant color is significantly more vibrant and has decent presence
            if (mostVibrantColor.oklch.c > bestColor.oklch.c * 1.2 &&
                mostVibrantColor.size * 2 > bestColor.size * 0.3) {
                finalColor = mostVibrantColor;
            } else {
                finalColor = bestColor;
            }
        } else {
            finalColor = bestColor || mostVibrantColor;
        }

        // Enhance the selected color
        const isRed = (finalColor.oklch.h >= 20 && finalColor.oklch.h <= 40);
        const maxFinalChroma = isRed ? 0.25 : 0.3;

        // Smart enhancement based on current chroma
        let chromaMultiplier = 1.2;
        if (finalColor.oklch.c < 0.1) {
            chromaMultiplier = 1.8; // Boost more if current chroma is low
        } else if (finalColor.oklch.c > 0.2) {
            chromaMultiplier = 1.1; // Boost less if already quite saturated
        }

        const enhancedRgb = oklchToRGB(
            0.72,
            Math.min(maxFinalChroma, finalColor.oklch.c * chromaMultiplier),
            finalColor.oklch.h
        );

        // Final safety check
        if (isColorTooHarsh(enhancedRgb[0], enhancedRgb[1], enhancedRgb[2])) {
            return oklchToRGB(
                0.75,
                Math.min(0.2, finalColor.oklch.c),
                finalColor.oklch.h
            );
        }

        // If saturation is less than 0.2, boost it to 0.3
        // if (rgbToHsl(enhancedRgb[0], enhancedRgb[1], enhancedRgb[2])[1] < 0.2) {
        //     console.log("Boosting saturation",);
        //     let newhsl = rgbToHsl(enhancedRgb[0], enhancedRgb[1], enhancedRgb[2]);
        //     let newenhancedRgb = hslToRgb(newhsl[0], 0.3, newhsl[2]);

        //     return [newenhancedRgb[0], newenhancedRgb[1], newenhancedRgb[2]];
        // }

        return enhancedRgb;
    }

    // Average colour of a region of the art, in linear light. Fractions of
    // the image size; returns null when the region is fully transparent.
    function averageArtRegion(imageData, width, height, x0, x1, y0, y1) {
        const data = imageData.data
        let r = 0, g = 0, b = 0, count = 0
        const xs = Math.floor(width * x0), xe = Math.ceil(width * x1)
        const ys = Math.floor(height * y0), ye = Math.ceil(height * y1)

        for (let y = ys; y < ye; y += 2) {
            for (let x = xs; x < xe; x += 2) {
                const i = (y * width + x) * 4
                if (data[i + 3] < 125) continue
                r += linearize(data[i] / 255)
                g += linearize(data[i + 1] / 255)
                b += linearize(data[i + 2] / 255)
                count++
            }
        }
        return count === 0 ? null : [r / count, g / count, b / count]
    }

    // Settle a linear-light colour into a lightness/chroma range that white
    // vibrancy stays legible on.
    function settleBackdropColor(linear, minL, maxL, maxC) {
        const oklch = rgbToOKLCH(
            delinearize(linear[0]) * 255,
            delinearize(linear[1]) * 255,
            delinearize(linear[2]) * 255
        )
        const rgb = oklchToRGB(Math.max(minL, Math.min(maxL, oklch.l)), Math.min(maxC, oklch.c), oklch.h)
        return Qt.rgba(rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1.0)
    }

    // Apple Music full-art backdrop: the colour the art "ends" on, from its
    // bottom band.
    function getArtBackdropColor(imageData, width, height) {
        const linear = averageArtRegion(imageData, width, height, 0, 1, 0.82, 1)
        return linear ? settleBackdropColor(linear, 0.26, 0.44, 0.13) : null
    }

    // Dynamic backdrop palette: left / centre / right of the art's bottom
    // band (the blobs right under the art, so they continue it), then of its
    // middle band (deeper blobs, for variety). Missing regions fall back to
    // the flat backdrop colour.
    function getArtPalette(imageData, width, height, fallback) {
        const bands = [[0.78, 1.0], [0.42, 0.72]]
        const columns = [[0, 0.36], [0.32, 0.68], [0.64, 1.0]]
        const palette = []
        for (const band of bands) {
            for (const column of columns) {
                const linear = averageArtRegion(imageData, width, height,
                                                column[0], column[1], band[0], band[1])
                palette.push(linear ? settleBackdropColor(linear, 0.24, 0.48, 0.15) : fallback)
            }
        }
        return palette
    }

    // Check if image is predominantly gray
    function isImageMostlyGray(imageData) {
        const data = imageData.data;
        let grayCount = 0;
        let totalPixels = 0;

        for (let i = 0; i < data.length; i += 4) {
            if (data[i + 3] < 125) continue; // Skip transparent pixels

            const r = data[i];
            const g = data[i + 1];
            const b = data[i + 2];

            // Check if pixel is close to gray
            const max = Math.max(r, g, b);
            const min = Math.min(r, g, b);
            if ((max - min) <= 20) { // Tolerance for considering a pixel gray
                grayCount++;
            }
            totalPixels++;
        }

        return (grayCount / totalPixels) > 0.7; // Consider gray if 70% pixels are gray
    }

    function prettyPrintColor(color) {
        // Print color in a square in the terminal
        const size = 10;
        const colorStr = `\x1b[48;2;${color[0]};${color[1]};${color[2]}m${' '.repeat(size)}\x1b[0m`;
        console.log(colorStr);
    }

    Canvas {
        id: hiddenCanvas
        visible: false
        width: 300
        height: 300

        Image {
            id: hiddenImage
            visible: false
            width: parent.width
            height: parent.height
            source: player.artUrl || Qt.resolvedUrl("assets/default_album_art.svg")

            onStatusChanged: {
                if (status === Image.Ready) {
                    hiddenCanvas.requestPaint();
                } else {
                    console.error("Image not ready, no color extracted");

                    // Return to default color
                    widget.dominantColor = plasmoid.configuration.useCustomColor ? plasmoid.configuration.accentColor : Qt.rgba(1, 1, 1, 0.45);
                    // Keep the backdrop through Loading so it glides to the
                    // next art's colour instead of flashing the default.
                    if (status === Image.Error) {
                        widget.artBackdropColor = widget.defaultArtBackdropColor;
                    }
                }
            }
        }

        onPaint: {
            if (hiddenImage.status === Image.Ready) {
                var ctx = getContext('2d');
                ctx.drawImage(hiddenImage, 0, 0, width, height);
                var imageData = ctx.getImageData(0, 0, width, height);

                // Get dominant color using k-means
                var dominantRgb = getDominantColor(imageData);

                // Convert to OKLCH for adjustment
                var dominantOklch = rgbToOKLCH(dominantRgb[0], dominantRgb[1], dominantRgb[2]);

                // Adjust the color for UI use
                var adjustedRgb = oklchToRGB(
                    0.75,                         // Fixed lightness for UI
                    Math.min(0.3, dominantOklch.c * 1.2), // Boost chroma but cap it
                    dominantOklch.h              // Keep original hue
                );

                widget.dominantColor = Qt.rgba(
                    adjustedRgb[0]/255,
                    adjustedRgb[1]/255,
                    adjustedRgb[2]/255,
                    1.0
                );

                widget.artBackdropColor = getArtBackdropColor(imageData, width, height)
                                          || widget.defaultArtBackdropColor;
                widget.artBackdropPalette = getArtPalette(imageData, width, height,
                                                          widget.artBackdropColor);

                // Debug print the dominant color
                console.log("Dominant color:");
                prettyPrintColor(dominantRgb);


                console.log("Adjusted color:");
                prettyPrintColor(adjustedRgb);

            }
        }
    }

    fullRepresentation: Item {
        id: fullRep
        // Apple Music style: opens hugging its content; the popup can then be
        // resized taller (phone-like). The art is square, so the minimum
        // height follows the width.
        Layout.preferredWidth: widget.appleMusicStyle ? 340 : Math.max(330, imageContainer.width + 10)  // Minimum width of 300
        Layout.preferredHeight: widget.appleMusicStyle ? appleMusicLoader.fullRepHeight : Math.max(330, imageContainer.height + 10)  // Minimum height of 300
        Layout.minimumWidth: widget.appleMusicStyle ? 300 : 330
        // Set minimum height to the content height
        Layout.minimumHeight: widget.appleMusicStyle ? appleMusicLoader.fullRepHeight : column.implicitHeight

        Layout.maximumWidth: 500

        HoverHandler {
            id: fullRepHover
        }

        // Pin: keep the popup open while tuning settings
        PlasmaComponents3.ToolButton {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Kirigami.Units.smallSpacing
            z: 100
            icon.name: "window-pin"
            checkable: true
            checked: plasmoid.configuration.pin
            onToggled: plasmoid.configuration.pin = checked
            opacity: checked || fullRepHover.hovered ? (checked ? 1.0 : 0.6) : 0
            visible: opacity > 0
            Behavior on opacity {
                NumberAnimation { duration: 150 }
            }
            PlasmaComponents3.ToolTip {
                text: i18n("Keep Open")
            }
        }

        // Apple Music style full player (replaces the classic column below).
        // Same -10 margins as the classic column so it reaches the frame edge.
        Loader {
            id: appleMusicLoader
            anchors.fill: parent
            anchors.margins: -10
            active: widget.appleMusicStyle
            readonly property real fullRepHeight: item ? Math.max(0, item.implicitHeight - 20) : 0

            sourceComponent: AppleMusicPlayer {
                media: player
                fullArt: plasmoid.configuration.appleMusicFullArt
                expanded: widget.expanded
                backdropColor: widget.artBackdropColor
                artPalette: widget.artBackdropPalette
                dynamicBackdrop: plasmoid.configuration.appleMusicDynamicBackdrop
                musicWave: plasmoid.configuration.appleMusicMusicWave
                glassRim: plasmoid.configuration.appleMusicGlassRim
                waveIndicator: plasmoid.configuration.appleMusicWaveIndicator
                textSwapDir: widget.textSwapDir
                scrollingSpeed: plasmoid.configuration.textScrollingSpeed
                onPreviousRequested: {
                    widget.textSwapDir = -1  // glide right
                    player.previous()
                }
                onNextRequested: {
                    widget.textSwapDir = 1  // glide left
                    player.next()
                }
            }
        }

        ColumnLayout {
            id: column
            visible: !widget.appleMusicStyle
            clip: true
            // Clip everything (incl. the visualizer overflow) to a rounded
            // rect. Plasma's SVG theme hints don't tell us the bg corner
            // radius, so the bottom rounding is a manual, configurable knob.
            layer.enabled: true
            layer.effect: OpacityMask {
                maskSource: Item {
                    width: column.width
                    height: column.height
                    // Inset 1px on left/right/bottom so the clip lines up
                    // with the theme bg edge (contents otherwise poke 1px
                    // past the SVG's visible border).
                    Rectangle {
                        x: 2
                        y: 0
                        width: parent.width - 4
                        height: parent.height - 2
                        topLeftRadius: 13
                        topRightRadius: 13
                        bottomLeftRadius: plasmoid.configuration.bottomCornerRadius
                        bottomRightRadius: plasmoid.configuration.bottomCornerRadius
                        antialiasing: true
                    }
                }
            }


            // spacing: 0
            anchors.fill: parent
            anchors.margins: {
                left: -12
                right: -12
                top: 0
                bottom: -10
            }
            antialiasing: true

            spacing: Kirigami.Units.largeSpacing

            // Debug MPRIS source
            // Text {
            //     id: sourceNameText
            //     // text: "MPRIS Source: " + mpris2Source.currentPlayer.identity.toLowerCase()
            //     text: "MPRIS Source: " + mpris2Source.sourceName
            //     color: Kirigami.Theme.textColor
            //     font.pixelSize: 12
            //     anchors.horizontalCenter: parent.horizontalCenter
            //     // Add bottom padding
            //     Layout.bottomMargin: 20
            // }


            Rectangle {
                id: imageContainer
                // Layout.alignment: Qt.AlignHCenter
                // Align to <- Horizontal Center -> and ↑ Top
                Layout.alignment: Qt.AlignHCenter | Qt.AlignTop


                Layout.preferredWidth: Math.min(fullRep.width - 10, fullRep.height - 160)
                Layout.preferredHeight: Layout.preferredWidth
                Layout.topMargin: plasmoid.configuration.beforeAlbumCover
                // Layout.bottomMargin: 10
                color: "transparent"

                // Add radius to the Rectangle
                radius: plasmoid.configuration.albumCoverRadius  // Adjust this value to control corner roundness

                layer.enabled: true
                layer.effect: DropShadow {
                    transparentBorder: true
                    horizontalOffset: 0
                    verticalOffset: 6
                    radius: 30
                    samples: 50
                    color: Qt.rgba(0, 0, 0, 0.35)  // Semi-transparent black
                    spread: 0.03
                    cached: true
                }

                AlbumArt {
                    id: albumArt
                    anchors.fill: parent
                    source: player.artUrl || Qt.resolvedUrl("assets/default_album_art.svg")
                    fallback: Qt.resolvedUrl("assets/default_album_art.svg")
                    radius: imageContainer.radius
                }
            }

            SongSwapText {
                Layout.alignment: Qt.AlignHCenter
                // Add margin before song name
                Layout.topMargin: plasmoid.configuration.beforeSongName
                // Add margin after song name
                Layout.bottomMargin: plasmoid.configuration.afterSongName

                // Block matches the album-art width and stays centered; the
                // text is aligned left/center within it (see ScrollingText).
                blockWidth: imageContainer.width
                centerContent: plasmoid.configuration.centerPlayerText
                dir: widget.textSwapDir
                trigger: player.title

                ScrollingText {
                    id: titleText
                    Layout.preferredWidth: Math.min(imageContainer.width, maxWidth)
                    // horizontalAlignment: Text.AlignHCenter

                    speed: plasmoid.configuration.textScrollingSpeed
                    font: widget.fullPlayerSongNameFont
                    maxWidth: imageContainer.width
                    text: player.title

                    /*
                    * If accented song name is enabled
                    *   if custom color is enabled, use the custom color
                    *   else use the dominant color
                    * else use the default color
                    */
                    textColor: plasmoid.configuration.accentedSongName ? (plasmoid.configuration.useCustomColor ? plasmoid.configuration.accentColor : widget.dominantColor) : 'white'
                    accented: plasmoid.configuration.accentedSongName
                    fullRepresentation: true
                }
            }

            SongSwapText {
                Layout.alignment: Qt.AlignHCenter
                // Add margin after artist name
                Layout.bottomMargin: plasmoid.configuration.afterArtistName

                blockWidth: imageContainer.width
                centerContent: plasmoid.configuration.centerPlayerText
                dir: widget.textSwapDir
                trigger: player.artists

                ScrollingText {
                    id: artistText
                    Layout.preferredWidth: Math.min(imageContainer.width, maxWidth)

                    speed: plasmoid.configuration.textScrollingSpeed
                    font: widget.fullPlayerArtistNameFont
                    maxWidth: imageContainer.width
                    text: player.artists
                    opacity: 0.88

                    /*
                    * If accented artist name is enabled
                    *   if custom color is enabled, use the custom color
                    *   else use the dominant color
                    * else use the default color
                    */
                    textColor: plasmoid.configuration.accentedArtistName ? (plasmoid.configuration.useCustomColor ? plasmoid.configuration.accentColor : widget.dominantColor) : 'white'
                    accented: plasmoid.configuration.accentedArtistName
                    fullRepresentation: true

                    Connections {
                        target: widget
                        function onDominantColorChanged() {
                            console.log("Dominant color updated in ScrollingText:", widget.dominantColor);
                        }
                    }
                }
            }


            TrackPositionSlider {
                Layout.preferredWidth: imageContainer.width
                Layout.alignment: Qt.AlignHCenter
                Layout.leftMargin: 10
                Layout.rightMargin: 10

                // Customize appearance
                trackColor: "#30FFFFFF"
                // handleColor: "#FFFFFF"
                trackThickness: 3
                handleSize: 15
                handleRadius: handleSize / 2  // Circle
                showHandleOnHover: true

                progressColor: widget.dominantColor
                progressColorOnHover: widget.dominantColor
                defaultForegroundColor: widget.defaultForegroundColor

                timeFont: widget.timerFont

                // Original properties
                songPosition: player.songPosition
                songLength: player.songLength
                // Hidden classic player shouldn't keep polling the position.
                playing: player.playbackStatus === Mpris.PlaybackStatus.Playing && !widget.appleMusicStyle
                lossless: player.lossless
                enableChangePosition: player.canSeek
                onRequireChangePosition: (position) => player.setPosition(position)
                onRequireUpdatePosition: () => player.updatePosition()
            }

            Item {
                id: controlsContainer
                Layout.preferredWidth: Kirigami.Units.gridUnit * 16
                Layout.preferredHeight: playerControls.implicitHeight + 10//+ visualizer.height // 10% overlap
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: plasmoid.configuration.beforePlayerControls
                Layout.bottomMargin: plasmoid.configuration.afterPlayerControls

                // Add visualizer first (will be behind due to z-ordering)
                MusicVisualizer {
                    id: visualizer
                    // Anchor to the fullRep (main container) instead of controlsContainer
                    width: fullRep.width
                    height: 80
                    // Center horizontally relative to controlsContainer
                    x: (controlsContainer.width - width) / 2
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: plasmoid.configuration.vizOffsetY
                    z: 0

                    // Scale whole viz from its bottom center, proportions kept
                    transform: Scale {
                        origin.x: visualizer.width / 2
                        origin.y: visualizer.height
                        xScale: plasmoid.configuration.vizScale
                        yScale: plasmoid.configuration.vizScale
                    }

                    // Stop the backend socket and animation while the classic player is hidden.
                    isPlaying: player.playbackStatus === Mpris.PlaybackStatus.Playing && !widget.appleMusicStyle
                    accentColor: widget.dominantColor
                    intensity: plasmoid.configuration.vizIntensity
                    bellWidth: plasmoid.configuration.vizBellWidth
                    bellFloor: plasmoid.configuration.vizBellFloor
                    reactivity: plasmoid.configuration.vizReactivity
                    punch: plasmoid.configuration.vizPunch
                    glowRadius: plasmoid.configuration.vizGlowRadius
                    motionTrail: plasmoid.configuration.vizMotionTrail
                    trailLength: plasmoid.configuration.vizTrailLength
                    streakSoften: plasmoid.configuration.vizStreakSoften
                    capHueMode: plasmoid.configuration.vizCapHueMode
                    capSize: plasmoid.configuration.vizCapSize
                    visible: plasmoid.configuration.audioVisualization
                }

                // Move existing player controls here
                RowLayout {
                    id: playerControls
                    spacing: plasmoid.configuration.controlsRowSpacing

                    // Center the row within the container
                    anchors.centerIn: parent
                    // Don't fill the width to keep buttons centered
                    width: implicitWidth
                    z: 1

                    CommandIcon {
                        enabled: player.canChangeShuffle
                        Layout.alignment: Qt.AlignHCenter
                        size: Kirigami.Units.iconSizes.medium - 7
                        // property real iconScale: 0.65
                        source: iconSources.shuffleOn
                        onClicked: player.setShuffle(player.shuffle === Mpris.ShuffleStatus.Off ? Mpris.ShuffleStatus.On : Mpris.ShuffleStatus.Off)
                        active: player.shuffle === Mpris.ShuffleStatus.On
                        // iconColor: player.shuffle === Mpris.ShuffleStatus.On ? widget.dominantColor : Kirigami.Theme.textColor

                        opacity: player.shuffle === Mpris.ShuffleStatus.On ? 1.0 : 0.35
                        Behavior on opacity {
                            NumberAnimation { duration: 150 }
                        }

                        /*
                        * If accented buttons is enabled
                        *   if custom color is enabled, use the custom color
                        *   else use the dominant color
                        * else use the default color
                        */
                        iconColor: player.shuffle === Mpris.ShuffleStatus.On ?
                        (plasmoid.configuration.accentedButtons && !plasmoid.configuration.useCustomColor ? widget.dominantColor : plasmoid.configuration.accentColor) : defaultForegroundColor
                    }

                    RowLayout {
                        spacing: plasmoid.configuration.playerControlsSpacing

                        CommandIcon {
                            enabled: player.canGoPrevious
                            Layout.alignment: Qt.AlignHCenter
                            size: Kirigami.Units.iconSizes.medium - 7
                            // source: "player_prev"
                            source: iconSources.prev
                            onClicked: {
                                widget.textSwapDir = -1  // glide right
                                player.previous()
                                // Call forceUpdateScroll() from the ScrollingText.qml
                                titleText.forceUpdateScroll()
                                artistText.forceUpdateScroll()
                            }
                        }

                        CommandIcon {
                            enabled: player.playbackStatus === Mpris.PlaybackStatus.Playing ? player.canPause : player.canPlay
                            Layout.alignment: Qt.AlignHCenter
                            size: Kirigami.Units.iconSizes.large + 2
                            source: player.playbackStatus === Mpris.PlaybackStatus.Playing ? iconSources.pause : iconSources.play

                            onClicked: {
                                player.playPause()
                                titleText.forceUpdateScroll()
                                artistText.forceUpdateScroll()
                            }
                        }

                        CommandIcon {
                            enabled: player.canGoNext
                            Layout.alignment: Qt.AlignHCenter
                            size: Kirigami.Units.iconSizes.medium - 7
                            // source: "player_next"
                            source: iconSources.next
                            onClicked: {
                                widget.textSwapDir = 1  // glide left
                                player.next()
                                // Call forceUpdateScroll() from the ScrollingText.qml
                                titleText.forceUpdateScroll()
                                artistText.forceUpdateScroll()
                            }
                        }
                    }

                    CommandIcon {
                        id: repeatButton
                        enabled: player.canChangeLoopStatus
                        Layout.alignment: Qt.AlignHCenter
                        size: Kirigami.Units.iconSizes.medium - 7
                        // Scale down icon
                        // property real iconScale: 0.65

                        // Choose icon based on loop status
                        // source: player.loopStatus === Mpris.LoopStatus.Track ? iconSources.repeatTrack : player.loopStatus === Mpris.LoopStatus.None ? iconSources.repeatOff : iconSources.repeatAll

                        source: player.loopStatus === Mpris.LoopStatus.Track ? iconSources.repeatTrack : iconSources.repeatAll
                        // iconColor: player.loopStatus !== Mpris.LoopStatus.None ? widget.dominantColor : Kirigami.Theme.textColor

                        /*
                        * If accented buttons is enabled
                        *   if custom color is enabled, use the custom color
                        *   else use the dominant color
                        * else use the default color
                        */
                        iconColor: player.loopStatus !== Mpris.LoopStatus.None ?
                        (plasmoid.configuration.accentedButtons && !plasmoid.configuration.useCustomColor ? widget.dominantColor : plasmoid.configuration.accentColor) : defaultForegroundColor


                        // Default opacity is 0.4 for None, 0.8 for others
                        // property real baseOpacity: player.loopStatus === Mpris.LoopStatus.None ? 0.4 : 0.8

                        // Set opacity based on loop status
                        opacity: player.loopStatus === Mpris.LoopStatus.None ? 0.35 : 1

                        Behavior on opacity {
                            NumberAnimation { duration: 150 }
                        }

                        onClicked: () => {
                            let status = Mpris.LoopStatus.None;
                            if (player.loopStatus === Mpris.LoopStatus.None)
                                status = Mpris.LoopStatus.Track;
                            else if (player.loopStatus === Mpris.LoopStatus.Track)
                                status = Mpris.LoopStatus.Playlist;
                            player.setLoopStatus(status);
                        }
                    }
                }
            }
        }
    }
}
