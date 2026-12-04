import QtQuick 2.0
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.15
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kcmutils as KCM
import QtQuick.Dialogs as QtDialogs
import org.kde.plasma.private.mpris as Mpris

KCM.SimpleKCM {
    id: configPage

    property bool useCustomColor: false
    property bool progressBarAccentOnHover: true
    property alias cfg_appleMusicStyle: appleMusicStyle.checked
    property alias cfg_appleMusicFullArt: appleMusicFullArt.checked
    property alias cfg_appleMusicDynamicBackdrop: appleMusicDynamicBackdrop.checked
    property alias cfg_appleMusicMusicWave: appleMusicMusicWave.checked
    property alias cfg_appleMusicGlassRim: appleMusicGlassRim.checked
    property alias cfg_appleMusicWaveIndicator: appleMusicWaveIndicator.checked
    property alias cfg_panelIcon: panelIcon.value
    property alias cfg_useAlbumCoverAsPanelIcon: useAlbumCoverAsPanelIcon.checked
    property alias cfg_useCustomPanelAppIconSize: useCustomPanelAppIconSize.checked
    property alias cfg_panelAppIconSize: panelAppIconSize.value
    property alias cfg_albumCoverRadius: albumCoverRadius.value
    property alias cfg_bottomCornerRadius: bottomCornerRadius.value
    property alias cfg_commandsInPanel: commandsInPanel.checked
    property alias cfg_maxSongWidthInPanel: maxSongWidthInPanel.value
    property var cfg_allowedSources: []

    function addAllowedSource(name) {
        const clean = String(name || "").trim()
        if (!clean)
            return
        const list = [...(cfg_allowedSources || [])]
        if (list.some(n => n.toLowerCase() === clean.toLowerCase()))
            return
        list.push(clean)
        cfg_allowedSources = list
    }

    function removeAllowedSource(index) {
        const list = [...(cfg_allowedSources || [])]
        list.splice(index, 1)
        cfg_allowedSources = list
    }

    // Open MPRIS players, offered as suggestions when adding a source.
    Mpris.Mpris2Model {
        id: openPlayers
        function names() {
            const seen = []
            for (let i = 0; i < rowCount(); i++) {
                const p = data(index(i, 0), Qt.UserRole + 1)
                if (!p)
                    continue
                const name = p.desktopEntry || p.identity
                if (name && seen.indexOf(name) < 0)
                    seen.push(name)
            }
            return seen
        }
    }
    property alias cfg_textScrollingSpeed: textScrollingSpeed.value
    property alias cfg_separateText: separateText.checked
    property alias cfg_textScrollingBehaviour: scrollingBehaviourRadio.value

    // property alias cfg_useCustomFont: customFontCheckbox.checked
    // property alias cfg_customFont: fontDialog.fontChosen

    property alias cfg_accentedSongName: accentedSongName.checked
    property alias cfg_accentedArtistName: accentedArtistName.checked
    property alias cfg_accentedButtons: accentedButtons.checked
    property alias cfg_accentColor: colorDialog.selectedColor
    property alias cfg_accentedProgressBar: accentedProgressBar.checked
    property alias cfg_progressBarAccentOnHover: configPage.progressBarAccentOnHover
    property alias cfg_useCustomColor: configPage.useCustomColor

    // Mini Player font properties
    property alias cfg_miniPlayerSongNameUseCustomFont: miniPlayerSongNameFontCheckbox.checked
    property alias cfg_miniPlayerSongNameFont: miniPlayerSongNameFontDialog.fontChosen
    property alias cfg_miniPlayerSongNameCapitalize: miniPlayerSongNameCapitalize.checked
    property double cfg_miniPlayerSongNameSpacing: 0.00

    property alias cfg_miniPlayerArtistNameUseCustomFont: miniPlayerArtistNameFontCheckbox.checked
    property alias cfg_miniPlayerArtistNameFont: miniPlayerArtistNameFontDialog.fontChosen
    property alias cfg_miniPlayerArtistNameCapitalize: miniPlayerArtistNameCapitalize.checked
    property double cfg_miniPlayerArtistNameSpacing: 0.00

    // Full Player font properties
    property alias cfg_fullPlayerSongNameUseCustomFont: fullPlayerSongNameFontCheckbox.checked
    property alias cfg_fullPlayerSongNameFont: fullPlayerSongNameFontDialog.fontChosen
    property alias cfg_fullPlayerSongNameCapitalize: fullPlayerSongNameCapitalize.checked
    property double cfg_fullPlayerSongNameSpacing: 0.00

    property alias cfg_fullPlayerArtistNameUseCustomFont: fullPlayerArtistNameFontCheckbox.checked
    property alias cfg_fullPlayerArtistNameFont: fullPlayerArtistNameFontDialog.fontChosen
    property alias cfg_fullPlayerArtistNameCapitalize: fullPlayerArtistNameCapitalize.checked
    property double cfg_fullPlayerArtistNameSpacing: 0.00

    property alias cfg_timerUseCustomFont: timerFontCheckbox.checked
    property alias cfg_timerFont: timerFontDialog.fontChosen
    property alias cfg_timerCapitalize: timerCapitalize.checked
    property double cfg_timerSpacing: 0.00

    // Margin & Spacing properties
    property alias cfg_beforeAlbumCover: beforeAlbumCover.value
    property alias cfg_beforeSongName: beforeSongName.value
    property alias cfg_afterSongName: afterSongName.value
    property alias cfg_afterArtistName: afterArtistName.value
    property alias cfg_beforePlayerControls: beforePlayerControls.value
    property alias cfg_afterPlayerControls: afterPlayerControls.value
    property alias cfg_playerControlsSpacing: playerControlsSpacing.value
    property alias cfg_controlsRowSpacing: controlsRowSpacing.value
    property alias cfg_miniPlayerLeftMargin: miniPlayerLeftMargin.value
    property alias cfg_miniPlayerRightMargin: miniPlayerRightMargin.value
    property alias cfg_miniPlayerIconTextSpacing: miniPlayerIconTextSpacing.value
    property alias cfg_miniPlayerTextControlsSpacing: miniPlayerTextControlsSpacing.value
    property alias cfg_miniPlayerControlsOnHover: miniPlayerControlsOnHover.checked
    property alias cfg_miniPlayerMediaButtonScale: miniPlayerMediaButtonScale.value
    property alias cfg_miniPlayerSourceIconVerticalOffset: miniPlayerSourceIconVerticalOffset.value
    property alias cfg_miniPlayerTextVerticalOffset: miniPlayerTextVerticalOffset.value
    property alias cfg_miniPlayerMediaControlsVerticalOffset: miniPlayerMediaControlsVerticalOffset.value
    property alias cfg_showHoverBackground: showHoverBackground.checked
    property alias cfg_centerPlayerText: centerPlayerText.checked


    // Audio visualization
    property alias cfg_audioVisualization: audioVisualization.checked
    property alias cfg_vizBellWidth: vizBellWidth.value
    property alias cfg_vizBellFloor: vizBellFloor.value
    property alias cfg_vizReactivity: vizReactivity.value
    property alias cfg_vizPunch: vizPunch.value
    property alias cfg_vizIntensity: vizIntensity.value
    property alias cfg_vizGlowRadius: vizGlowRadius.value
    property alias cfg_vizMotionTrail: vizMotionTrail.checked
    property alias cfg_vizTrailLength: vizTrailLength.value
    property alias cfg_vizStreakSoften: vizStreakSoften.value
    property alias cfg_vizOffsetY: vizOffsetY.value
    property alias cfg_vizScale: vizScale.value
    property alias cfg_vizCapHueMode: vizCapHueMode.currentIndex
    property alias cfg_vizCapSize: vizCapSize.value

    // Helper functions to get effective fonts with fallback
    function getEffectiveMiniPlayerSongNameFont() {
        return miniPlayerSongNameFontCheckbox.checked && miniPlayerSongNameFontDialog.fontChosen.family ?
               miniPlayerSongNameFontDialog.fontChosen :
               Qt.font({})
    }

    function getEffectiveMiniPlayerArtistNameFont() {
        return miniPlayerArtistNameFontCheckbox.checked && miniPlayerArtistNameFontDialog.fontChosen.family ?
               miniPlayerArtistNameFontDialog.fontChosen :
               Qt.font({})
    }

    function getEffectiveFullPlayerSongNameFont() {
        return fullPlayerSongNameFontCheckbox.checked && fullPlayerSongNameFontDialog.fontChosen.family ?
               fullPlayerSongNameFontDialog.fontChosen :
               Qt.font({})
    }

    function getEffectiveFullPlayerArtistNameFont() {
        return fullPlayerArtistNameFontCheckbox.checked && fullPlayerArtistNameFontDialog.fontChosen.family ?
               fullPlayerArtistNameFontDialog.fontChosen :
               Qt.font({})
    }

    function getEffectiveTimerFont() {
        return timerFontCheckbox.checked && timerFontDialog.fontChosen.family ?
               timerFontDialog.fontChosen :
               Qt.font({})
    }

    // Helper function to format font info text
    function formatFontInfo(fontObj) {
        if (!fontObj || !fontObj.family) return ""
        return i18n("%2pt, %3, %1", fontObj.family, fontObj.pointSize, fontObj.styleName)
    }

    // Helper function to validate and format spacing input
    function validateSpacing(text) {
        if (text === "") return 0.00
        const num = parseFloat(text)
        return isNaN(num) ? 0.00 : Math.max(-20.00, Math.min(20.00, num))
    }

    Kirigami.FormLayout {
        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Player style"
        }

        CheckBox {
            id: appleMusicStyle
            Kirigami.FormData.label: i18n("Full player:")
            text: i18n("Apple Music style")
        }

        CheckBox {
            id: appleMusicFullArt
            text: i18n("Full view album art")
            enabled: appleMusicStyle.checked
        }

        CheckBox {
            id: appleMusicWaveIndicator
            text: i18n("Now-playing bars beside the title")
            enabled: appleMusicStyle.checked
        }

        CheckBox {
            id: appleMusicDynamicBackdrop
            text: i18n("Dynamic colour backdrop")
            enabled: appleMusicStyle.checked && appleMusicFullArt.checked
        }

        CheckBox {
            id: appleMusicMusicWave
            text: i18n("Fade dances to the music")
            enabled: appleMusicStyle.checked && appleMusicFullArt.checked
        }

        CheckBox {
            id: appleMusicGlassRim
            text: i18n("Glass rim light over album art")
            enabled: appleMusicStyle.checked && appleMusicFullArt.checked
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Panel icon"
        }

        ConfigIcon {
            id: panelIcon
            Kirigami.FormData.label: i18n("Choose icon:")
        }

        CheckBox {
            id: useAlbumCoverAsPanelIcon
            Kirigami.FormData.label: i18n("Album cover:")
            text: i18n("Use album cover as panel icon")
        }

        CheckBox {
            id: useCustomPanelAppIconSize
            Kirigami.FormData.label: i18n("App icon:")
            text: i18n("Use custom source icon size")
            enabled: !useAlbumCoverAsPanelIcon.checked
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Source icon size:")
            enabled: !useAlbumCoverAsPanelIcon.checked && useCustomPanelAppIconSize.checked

            Slider {
                id: panelAppIconSize
                from: 12
                to: 96
                stepSize: 1
                Layout.preferredWidth: 200
            }

            SpinBox {
                from: panelAppIconSize.from
                to: panelAppIconSize.to
                stepSize: panelAppIconSize.stepSize
                value: panelAppIconSize.value
                onValueChanged: panelAppIconSize.value = value
            }

            Label {
                text: i18n("px")
            }
        }

        Kirigami.Separator {
            // Kirigami.FormData.isSection: true
            // Kirigami.FormData.label: "Mini player settings:"
        }

        CheckBox {
            id: showHoverBackground
            text: i18n("Show hover background")
        }

        CheckBox {
            id: centerPlayerText
            Kirigami.FormData.label: i18n("Text alignment:")
            text: i18n("Center align song & artist text")
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Sources"
        }

        ColumnLayout {
            Kirigami.FormData.label: i18n("Allowed players:")
            spacing: Kirigami.Units.smallSpacing

            Label {
                visible: !configPage.cfg_allowedSources || configPage.cfg_allowedSources.length === 0
                text: i18n("Any player (the list is empty)")
                opacity: 0.7
            }

            Repeater {
                model: configPage.cfg_allowedSources

                RowLayout {
                    required property string modelData
                    required property int index

                    Label {
                        text: modelData
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                        elide: Text.ElideRight
                    }
                    ToolButton {
                        icon.name: "list-remove"
                        display: AbstractButton.IconOnly
                        text: i18n("Remove")
                        onClicked: configPage.removeAllowedSource(index)
                    }
                }
            }

            RowLayout {
                ComboBox {
                    id: newSource
                    editable: true
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                    model: openPlayers.names()
                    onAccepted: configPage.addAllowedSource(editText)
                    // Refresh the suggestions when players come and go.
                    Connections {
                        target: openPlayers
                        function onRowsInserted() { newSource.model = openPlayers.names() }
                        function onRowsRemoved() { newSource.model = openPlayers.names() }
                    }
                }
                Button {
                    text: i18n("Add")
                    icon.name: "list-add"
                    onClicked: configPage.addAllowedSource(newSource.editText)
                }
            }

            Label {
                Layout.maximumWidth: Kirigami.Units.gridUnit * 22
                wrapMode: Text.WordWrap
                opacity: 0.7
                font: Kirigami.Theme.smallFont
                text: i18n("Only these players are shown, and only their own audio drives the visualizer, so other sound such as a browser tab playing in the background is ignored. Match by desktop file or player name, e.g. spotify, org.fooyin.fooyin, firefox. Among allowed players the widget switches to the one you last resumed.")
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Font settings"
        }

        ColumnLayout {
            id: miniPlayerFontSettings
            spacing: 20

            Label {
                text: "MINI PLAYER"
                font.bold: true
                font.pointSize: 10
                font.letterSpacing: 2
                opacity: 0.5
                Layout.bottomMargin: -10
                Layout.topMargin: 5
            }

            ColumnLayout {
                // spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Label {
                        text: i18n("Song name:")
                        font.weight: Font.ExtraBold
                        opacity: 0.7
                    }

                    Label {
                        visible: miniPlayerSongNameFontCheckbox.checked
                        text: formatFontInfo(getEffectiveMiniPlayerSongNameFont())
                        font: Qt.font({
                            family: getEffectiveMiniPlayerSongNameFont().family || Font.family,
                            pointSize: 12
                        })
                    }
                }

                RowLayout {
                    spacing: Kirigami.Units.smallSpacing

                    CheckBox {
                        id: miniPlayerSongNameFontCheckbox
                        text: i18n("Use custom font")
                    }

                    Button {
                        text: i18n("Choose font...")
                        icon.name: "settings-configure"
                        enabled: miniPlayerSongNameFontCheckbox.checked
                        onClicked: {
                            if (!miniPlayerSongNameFontDialog.selectedFont.family) {
                                miniPlayerSongNameFontDialog.selectedFont = Qt.application.font
                            }
                            miniPlayerSongNameFontDialog.open()
                        }
                    }

                    Item { Layout.fillWidth: true } // Spacer

                    Label {
                        visible: miniPlayerSongNameFontCheckbox.checked
                        text: i18n("Letter spacing:")
                    }

                    TextField {
                        id: miniPlayerSongNameSpacingField
                        visible: miniPlayerSongNameFontCheckbox.checked
                        text: cfg_miniPlayerSongNameSpacing.toFixed(2)
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 4
                        inputMethodHints: Qt.ImhFormattedNumbersOnly
                        validator: DoubleValidator { bottom: -20; top: 20; decimals: 2 }
                        onTextChanged: {
                            cfg_miniPlayerSongNameSpacing = validateSpacing(text)
                        }
                    }
                }

                CheckBox {
                    id: miniPlayerSongNameCapitalize
                    text: i18n("Capitalize text")
                    enabled: miniPlayerSongNameFontCheckbox.checked
                }
            }

            // Mini Player Artist Name (similar structure)
            ColumnLayout {
                // spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Label {
                        text: i18n("Artist name:")
                        font.weight: Font.ExtraBold
                        opacity: 0.7
                    }

                    Label {
                        visible: miniPlayerArtistNameFontCheckbox.checked
                        text: formatFontInfo(getEffectiveMiniPlayerArtistNameFont())
                        font: Qt.font({
                            family: getEffectiveMiniPlayerArtistNameFont().family || Font.family,
                            pointSize: 12
                        })
                    }
                }

                RowLayout {
                    spacing: Kirigami.Units.smallSpacing

                    CheckBox {
                        id: miniPlayerArtistNameFontCheckbox
                        text: i18n("Use custom font")
                    }

                    Button {
                        text: i18n("Choose font...")
                        icon.name: "settings-configure"
                        enabled: miniPlayerArtistNameFontCheckbox.checked
                        onClicked: {
                            if (!miniPlayerArtistNameFontDialog.selectedFont.family) {
                                miniPlayerArtistNameFontDialog.selectedFont = Qt.application.font
                            }
                            miniPlayerArtistNameFontDialog.open()
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Label {
                        visible: miniPlayerArtistNameFontCheckbox.checked
                        text: i18n("Letter spacing:")
                    }

                    TextField {
                        id: miniPlayerArtistNameSpacingField
                        visible: miniPlayerArtistNameFontCheckbox.checked
                        text: cfg_miniPlayerArtistNameSpacing.toFixed(2)
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 4
                        inputMethodHints: Qt.ImhFormattedNumbersOnly
                        validator: DoubleValidator { bottom: -20; top: 20; decimals: 2 }
                        onTextChanged: {
                            cfg_miniPlayerArtistNameSpacing = validateSpacing(text)
                        }
                    }
                }

                CheckBox {
                    id: miniPlayerArtistNameCapitalize
                    text: i18n("Capitalize text")
                    enabled: miniPlayerArtistNameFontCheckbox.checked
                }

            }
        }

        // Full Player Font Settings header
        ColumnLayout {
            id: fullPlayerFontSettings
            spacing: 20

            Label {
                text: i18n("FULL PLAYER")
                font.bold: true
                font.pointSize: 10
                font.letterSpacing: 2
                opacity: 0.5
                Layout.bottomMargin: -10
                Layout.topMargin: 30
            }

            ColumnLayout {
                id: fullPlayerSongNameFontSettings
                spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Label {
                        text: i18n("Song name:")
                        font.weight: Font.ExtraBold
                        opacity: 0.7
                    }

                    Label {
                        visible: fullPlayerSongNameFontCheckbox.checked
                        text: formatFontInfo(getEffectiveFullPlayerSongNameFont())
                        font: Qt.font({
                            family: getEffectiveFullPlayerSongNameFont().family || Font.family,
                            pointSize: 12
                        })
                    }
                }

                RowLayout {
                    spacing: Kirigami.Units.smallSpacing

                    CheckBox {
                        id: fullPlayerSongNameFontCheckbox
                        text: i18n("Use custom font")
                    }

                    Button {
                        text: i18n("Choose font...")
                        icon.name: "settings-configure"
                        enabled: fullPlayerSongNameFontCheckbox.checked
                        onClicked: {
                            if (!fullPlayerSongNameFontDialog.selectedFont.family) {
                                fullPlayerSongNameFontDialog.selectedFont = Qt.application.font
                            }
                            fullPlayerSongNameFontDialog.open()
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Label {
                        visible: fullPlayerSongNameFontCheckbox.checked
                        text: i18n("Letter spacing:")
                    }

                    TextField {
                        id: fullPlayerSongNameSpacingField
                        visible: fullPlayerSongNameFontCheckbox.checked
                        text: cfg_fullPlayerSongNameSpacing.toFixed(2)
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 4
                        inputMethodHints: Qt.ImhFormattedNumbersOnly
                        validator: DoubleValidator { bottom: -20; top: 20; decimals: 2 }
                        onTextChanged: {
                            cfg_fullPlayerSongNameSpacing = validateSpacing(text)
                        }
                    }
                }

                CheckBox {
                    id: fullPlayerSongNameCapitalize
                    text: i18n("Capitalize text")
                    enabled: fullPlayerSongNameFontCheckbox.checked
                }
            }

            // Full Player Artist Name
            ColumnLayout {
                spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Label {
                        text: i18n("Artist name:")
                        font.weight: Font.ExtraBold
                        opacity: 0.7
                    }

                    Label {
                        visible: fullPlayerArtistNameFontCheckbox.checked
                        text: formatFontInfo(getEffectiveFullPlayerArtistNameFont())
                        font: Qt.font({
                            family: getEffectiveFullPlayerArtistNameFont().family || Font.family,
                            pointSize: 12
                        })
                    }
                }

                RowLayout {
                    spacing: Kirigami.Units.smallSpacing

                    CheckBox {
                        id: fullPlayerArtistNameFontCheckbox
                        text: i18n("Use custom font")
                    }

                    Button {
                        text: i18n("Choose font...")
                        icon.name: "settings-configure"
                        enabled: fullPlayerArtistNameFontCheckbox.checked
                        onClicked: {
                            if (!fullPlayerArtistNameFontDialog.selectedFont.family) {
                                fullPlayerArtistNameFontDialog.selectedFont = Qt.application.font
                            }
                            fullPlayerArtistNameFontDialog.open()
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Label {
                        visible: fullPlayerArtistNameFontCheckbox.checked
                        text: i18n("Letter spacing:")
                    }

                    TextField {
                        id: fullPlayerArtistNameSpacingField
                        visible: fullPlayerArtistNameFontCheckbox.checked
                        text: cfg_fullPlayerArtistNameSpacing.toFixed(2)
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 4
                        inputMethodHints: Qt.ImhFormattedNumbersOnly
                        validator: DoubleValidator { bottom: -20; top: 20; decimals: 2 }
                        onTextChanged: {
                            cfg_fullPlayerArtistNameSpacing = validateSpacing(text)
                        }
                    }
                }

                CheckBox {
                    id: fullPlayerArtistNameCapitalize
                    text: i18n("Capitalize text")
                    enabled: fullPlayerArtistNameFontCheckbox.checked
                }
            }

            // Timer Font Settings
            ColumnLayout {
                spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Label {
                        text: i18n("Time labels:")
                        font.weight: Font.ExtraBold
                        opacity: 0.7
                    }

                    Label {
                        visible: timerFontCheckbox.checked
                        text: formatFontInfo(getEffectiveTimerFont())
                        font: Qt.font({
                            family: getEffectiveTimerFont().family || Font.family,
                            pointSize: 12
                        })
                    }
                }

                RowLayout {
                    spacing: Kirigami.Units.smallSpacing

                    CheckBox {
                        id: timerFontCheckbox
                        text: i18n("Use custom font")
                    }

                    Button {
                        text: i18n("Choose font...")
                        icon.name: "settings-configure"
                        enabled: timerFontCheckbox.checked
                        onClicked: {
                            if (!timerFontDialog.selectedFont.family) {
                                timerFontDialog.selectedFont = Qt.application.font
                            }
                            timerFontDialog.open()
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Label {
                        visible: timerFontCheckbox.checked
                        text: i18n("Letter spacing:")
                    }

                    TextField {
                        id: timerSpacingField
                        visible: timerFontCheckbox.checked
                        text: cfg_timerSpacing.toFixed(2)
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 4
                        inputMethodHints: Qt.ImhFormattedNumbersOnly
                        validator: DoubleValidator { bottom: -20; top: 20; decimals: 2 }
                        onTextChanged: {
                            cfg_timerSpacing = validateSpacing(text)
                        }
                    }
                }

                CheckBox {
                    id: timerCapitalize
                    text: i18n("Capitalize text")
                    enabled: timerFontCheckbox.checked
                    visible: false
                }
            }
        }


        // Font dialogs remain the same as before
        QtDialogs.FontDialog {
            id: miniPlayerSongNameFontDialog
            title: i18n("Choose Mini Player Song Name Font")
            property font fontChosen: Qt.font({
                family: Qt.application.font.family,
                pointSize: Qt.application.font.pointSize,
                weight: Font.Normal,
                italic: false
            })
            selectedFont: fontChosen
            onAccepted: { fontChosen = selectedFont }
        }

        QtDialogs.FontDialog {
            id: miniPlayerArtistNameFontDialog
            title: i18n("Choose Mini Player Artist Name Font")
            property font fontChosen: Qt.font({
                family: Qt.application.font.family,
                pointSize: Qt.application.font.pointSize,
                weight: Font.Normal,
                italic: false
            })
            selectedFont: fontChosen
            onAccepted: { fontChosen = selectedFont }
        }

        QtDialogs.FontDialog {
            id: fullPlayerSongNameFontDialog
            title: i18n("Choose Full Player Song Name Font")
            property font fontChosen: Qt.font({
                family: Qt.application.font.family,
                pointSize: Qt.application.font.pointSize,
                weight: Font.Normal,
                italic: false
            })
            selectedFont: fontChosen
            onAccepted: { fontChosen = selectedFont }
        }

        QtDialogs.FontDialog {
            id: fullPlayerArtistNameFontDialog
            title: i18n("Choose Full Player Artist Name Font")
            property font fontChosen: Qt.font({
                family: Qt.application.font.family,
                pointSize: Qt.application.font.pointSize,
                weight: Font.Normal,
                italic: false
            })
            selectedFont: fontChosen
            onAccepted: { fontChosen = selectedFont }
        }

        QtDialogs.FontDialog {
            id: timerFontDialog
            title: i18n("Choose Timer Font")
            property font fontChosen: Qt.font({
                family: Qt.application.font.family,
                pointSize: Qt.application.font.pointSize,
                weight: Font.Normal,
                italic: false
            })
            selectedFont: fontChosen
            onAccepted: { fontChosen = selectedFont }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Accent Colors"
        }

        // Radio button selector for either using the album cover color or a custom color
        RowLayout {
            spacing: 30
            RadioButton {
                // Align the radio button to the top
                Layout.alignment: Qt.AlignTop
                text: i18n("Album cover")
                checked: !cfg_useCustomColor
                onCheckedChanged: {
                    if (checked) {
                        cfg_useCustomColor = false
                    }
                }
            }
            ColumnLayout {
                RadioButton {
                    text: i18n("Custom color")
                    checked: cfg_useCustomColor
                    onCheckedChanged: {
                        if (checked) {
                            cfg_useCustomColor = true
                        }
                    }
                }

                RowLayout {
                    visible: cfg_useCustomColor
                    // Layout.leftMargin: -20
                    // Label {
                    //     text: i18n("Custom accent color:")
                    // }
                    Rectangle {
                        width: 30
                        height: 30
                        color: colorDialog.selectedColor || "#1d99f3"  // Default KDE blue
                        radius: 4
                        border.width: 1
                        border.color: Qt.rgba(0, 0, 0, 0.2)
                        MouseArea {
                            anchors.fill: parent
                            onClicked: colorDialog.open()
                        }
                    }
                    TextField {
                        text: colorDialog.selectedColor.toString()
                        placeholderText: "#RRGGBB"
                        inputMask: "\\#HHHHHH"
                        onTextChanged: {
                            // Only update if it's a valid hex color
                            if (text.match(/#[0-9A-Fa-f]{6}/)) {
                                colorDialog.selectedColor = text
                                cfg_accentColor = text
                            }
                        }
                        Layout.preferredWidth: 100
                    }
                }
            }

            Layout.topMargin: 10
            Layout.bottomMargin: 10
        }

        QtDialogs.ColorDialog {
            id: colorDialog
            title: i18n("Choose accent color")
            selectedColor: cfg_accentColor || "#1d99f3"  // Default KDE blue
            onAccepted: {
                cfg_accentColor = selectedColor
            }
        }

        // Description text
        Label {
            text: i18n("Use the accent color for the following elements:")
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            opacity: 0.5
            Layout.topMargin: 6
            Layout.bottomMargin: 6
        }

        CheckBox {
            id: accentedArtistName
            text: i18n("Artist name")
            // Kirigami.FormData.label: i18n("Album accent color for Artist text:")
        }

        CheckBox {
            id: accentedButtons
            text: i18n("Buttons (Repeat, Shuffle)")
            // Kirigami.FormData.label: i18n("Album accent color for Title text:")
        }

        CheckBox {
            id: accentedSongName
            text: i18n("Song name")
            // Kirigami.FormData.label: i18n("Album accent color for Title text:")
        }

        ColumnLayout {
            // Accent color settings for the progress bar
            CheckBox {
                id: accentedProgressBar
                text: i18n("Progress bar")
                checked: cfg_accentedProgressBar
                onCheckedChanged: {
                    cfg_accentedProgressBar = checked
                    // If accent is disabled, also disable hover mode
                    // if (!checked) {
                    //     cfg_progressBarAccentOnHover = false
                    // }
                }
            }

            // Radio button selector for accent behavior
            RowLayout {
                visible: accentedProgressBar.checked  // Only show when accent is enabled
                spacing: 30
                RadioButton {
                    Layout.alignment: Qt.AlignTop
                    text: i18n("On hover")
                    checked: cfg_progressBarAccentOnHover
                    onCheckedChanged: {
                        if (checked) {
                            cfg_progressBarAccentOnHover = true
                        }
                    }
                }
                ColumnLayout {
                    RadioButton {
                        text: i18n("Always")
                        checked: !cfg_progressBarAccentOnHover
                        onCheckedChanged: {
                            if (checked) {
                                cfg_progressBarAccentOnHover = false
                            }
                        }
                    }
                }

                Layout.topMargin: -5
                Layout.bottomMargin: 10
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Spacing"
        }

        // Description text
        Label {
            text: i18n("Adjust the vertical and horizontal spacing between elements:")
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            opacity: 0.5
            Layout.topMargin: 6
            Layout.bottomMargin: 6
        }

        // SpinBox {
        //     id: beforeAlbumCover
        //     from: -50
        //     to: 100
        //     stepSize: 1
        //     Kirigami.FormData.label: i18n("Before album cover:")
        // }

        ColumnLayout {
            Label {
                text: i18n("Mini player")
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                font.pointSize: 10
                font.letterSpacing: 2
                font.bold: true
                font.capitalization: Font.AllUppercase
                opacity: 0.5
                Layout.topMargin: 6
            }

            spacing: 2

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Label {
                    text: i18n("Left margin:")
                    Layout.minimumWidth: 160
                }
                SpinBox {
                    id: miniPlayerLeftMargin
                    from: 0
                    to: 100
                    stepSize: 1
                }
            }

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Label {
                    text: i18n("Right margin:")
                    Layout.minimumWidth: 160
                }
                SpinBox {
                    id: miniPlayerRightMargin
                    from: 0
                    to: 100
                    stepSize: 1
                }
            }

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Label {
                    text: i18n("Icon to title spacing:")
                    Layout.minimumWidth: 160
                }
                SpinBox {
                    id: miniPlayerIconTextSpacing
                    from: 0
                    to: 100
                    stepSize: 1
                }
            }

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Label {
                    text: i18n("Text to controls spacing:")
                    Layout.minimumWidth: 160
                }
                SpinBox {
                    id: miniPlayerTextControlsSpacing
                    from: 0
                    to: 100
                    stepSize: 1
                }
            }

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Label {
                    text: i18n("Media button size:")
                    Layout.minimumWidth: 160
                }
                Slider {
                    id: miniPlayerMediaButtonScale
                    from: 0.6
                    to: 1.4
                    stepSize: 0.05
                    Layout.preferredWidth: 140
                }
                Label {
                    text: miniPlayerMediaButtonScale.value.toFixed(2) + "x"
                    Layout.minimumWidth: 40
                }
            }

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Label {
                    text: i18n("Source icon vertical offset:")
                    Layout.minimumWidth: 160
                }
                Slider {
                    id: miniPlayerSourceIconVerticalOffset
                    from: -10
                    to: 10
                    stepSize: 0.1
                    Layout.preferredWidth: 140
                }
                Label {
                    text: miniPlayerSourceIconVerticalOffset.value.toFixed(1) + " px"
                    Layout.minimumWidth: 48
                }
            }

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Label {
                    text: i18n("Text vertical offset:")
                    Layout.minimumWidth: 160
                }
                Slider {
                    id: miniPlayerTextVerticalOffset
                    from: -10
                    to: 10
                    stepSize: 0.1
                    Layout.preferredWidth: 140
                }
                Label {
                    text: miniPlayerTextVerticalOffset.value.toFixed(1) + " px"
                    Layout.minimumWidth: 48
                }
            }

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Label {
                    text: i18n("Media controls vertical offset:")
                    Layout.minimumWidth: 160
                }
                Slider {
                    id: miniPlayerMediaControlsVerticalOffset
                    from: -10
                    to: 10
                    stepSize: 0.1
                    Layout.preferredWidth: 140
                }
                Label {
                    text: miniPlayerMediaControlsVerticalOffset.value.toFixed(1) + " px"
                    Layout.minimumWidth: 48
                }
            }

            CheckBox {
                id: miniPlayerControlsOnHover
                text: i18n("Only show media controls on hover")
            }
        }

        ColumnLayout {
            Label {
                text: i18n("Album cover")
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                font.pointSize: 10
                font.letterSpacing: 2
                font.bold: true
                font.capitalization: Font.AllUppercase
                opacity: 0.5
                Layout.topMargin: 6
            }

            spacing: 2

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Label {
                    text: i18n("Before album cover:")
                    Layout.minimumWidth: 160
                }
                SpinBox {
                    id: beforeAlbumCover
                    from: -50
                    to: 100
                    stepSize: 1
                }
            }

            Label {
                text: i18n("Album cover radius (full representation):")
                font.weight: Font.DemiBold
                font.pointSize: 10
                opacity: 0.5
                Layout.bottomMargin: -10
                Layout.topMargin: 10
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 10

                Slider {
                    id: albumCoverRadius
                    // Layout.fillWidth: true
                    Layout.minimumWidth: 250  // Ensures minimum width for better step visibility
                    from: 0
                    to: 30
                    stepSize: 1
                    Kirigami.FormData.label: i18n("Album cover radius:")
                }

                SpinBox {
                    id: albumCoverRadiusSpinBox
                    from: albumCoverRadius.from
                    to: albumCoverRadius.to
                    stepSize: albumCoverRadius.stepSize
                    value: albumCoverRadius.value
                    onValueChanged: albumCoverRadius.value = value
                }
            }

            Label {
                text: i18n("Bottom corner radius (full representation):")
                font.weight: Font.DemiBold
                font.pointSize: 10
                opacity: 0.5
                Layout.bottomMargin: -10
                Layout.topMargin: 10
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 10

                Slider {
                    id: bottomCornerRadius
                    Layout.minimumWidth: 250
                    from: 0
                    to: 40
                    stepSize: 1
                }

                SpinBox {
                    from: bottomCornerRadius.from
                    to: bottomCornerRadius.to
                    stepSize: bottomCornerRadius.stepSize
                    value: bottomCornerRadius.value
                    onValueChanged: bottomCornerRadius.value = value
                }
            }
        }

        // Text block margins
        ColumnLayout {
            Label {
                text: i18n("Text elements")
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                font.pointSize: 10
                font.letterSpacing: 2
                font.bold: true
                font.capitalization: Font.AllUppercase
                opacity: 0.5
                Layout.topMargin: 10
            }
            spacing: 2

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Label {
                    text: i18n("Before song name:")
                    Layout.minimumWidth: 160
                }
                SpinBox {
                    id: beforeSongName
                    from: -50
                    to: 100
                    stepSize: 1
                }
            }

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Label {
                    text: i18n("After song name:")
                    Layout.minimumWidth: 160
                }
                SpinBox {
                    id: afterSongName
                    from: -50
                    to: 100
                    stepSize: 1
                }
            }

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Label {
                    text: i18n("After artist name:")
                    Layout.minimumWidth: 160
                }
                SpinBox {
                    id: afterArtistName
                    from: -50
                    to: 100
                    stepSize: 1
                }
            }
        }

        // Player controls margins
        ColumnLayout {
            Label {
                text: i18n("Player controls")
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                font.pointSize: 10
                font.letterSpacing: 2
                font.bold: true
                font.capitalization: Font.AllUppercase
                opacity: 0.5
                Layout.topMargin: 10
            }
            spacing: 2

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Label {
                    text: i18n("Before controls:")
                    Layout.minimumWidth: 160
                }
                SpinBox {
                    id: beforePlayerControls
                    from: -50
                    to: 100
                    stepSize: 1
                }
            }

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Label {
                    text: i18n("After controls:")
                    Layout.minimumWidth: 160
                }
                SpinBox {
                    id: afterPlayerControls
                    from: -50
                    to: 100
                    stepSize: 1
                }
            }
        }

        // Player controls row spacing
        ColumnLayout {
            // Kirigami.FormData.label: i18n("Player controls row:")
            Label {
                text: i18n("Spacing between buttons")
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                font.pointSize: 10
                opacity: 0.5
                Layout.topMargin: 12
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 2
                font.bold: true
            }
            // Label {
            //     text: i18n("Adjust the horizontal spacing between player controls")
            //     textFormat: Text.PlainText
            //     wrapMode: Text.WordWrap
            //     opacity: 0.5
            //     font.pointSize: 10
            //     Layout.topMargin: -6
            //     Layout.bottomMargin: 6
            // }


            spacing: 2

            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Layout.topMargin: 6
                ColumnLayout {
                    Label {
                        text: i18n("Main controls spacing:")
                        Layout.minimumWidth: 160
                    }
                    Label {
                        text: '(Prev, Play/Pause, Next)'
                        font.pointSize: 10
                        opacity: 0.5
                        Layout.topMargin: -4
                    }
                }
                SpinBox {
                    id: playerControlsSpacing
                    from: -50
                    to: 100
                    stepSize: 1
                }
            }

            RowLayout {
                Layout.topMargin: 3
                spacing: Kirigami.Units.largeSpacing
                Label {
                    text: i18n("Full Row spacing:")
                    Layout.minimumWidth: 160
                }
                SpinBox {
                    id: controlsRowSpacing
                    from: -50
                    to: 100
                    stepSize: 1
                }
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Audio Visualization"
        }

        CheckBox {
            id: audioVisualization
            text: i18n("Enable audio visualization")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Bell width:")
            enabled: audioVisualization.checked
            Slider {
                id: vizBellWidth
                from: 0.15
                to: 0.9
                stepSize: 0.05
                Layout.preferredWidth: 200
            }
            Label { text: vizBellWidth.value.toFixed(2) }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Edge response:")
            enabled: audioVisualization.checked
            Slider {
                id: vizBellFloor
                from: 0
                to: 0.8
                stepSize: 0.05
                Layout.preferredWidth: 200
            }
            Label { text: vizBellFloor.value.toFixed(2) }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Reactivity:")
            enabled: audioVisualization.checked
            Slider {
                id: vizReactivity
                from: 0
                to: 1
                stepSize: 0.05
                Layout.preferredWidth: 200
            }
            Label { text: vizReactivity.value.toFixed(2) }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Punch:")
            enabled: audioVisualization.checked
            Slider {
                id: vizPunch
                from: 0.4
                to: 1.5
                stepSize: 0.05
                Layout.preferredWidth: 200
            }
            Label { text: vizPunch.value.toFixed(2) }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Intensity:")
            enabled: audioVisualization.checked
            Slider {
                id: vizIntensity
                from: 0.1
                to: 1.2
                stepSize: 0.05
                Layout.preferredWidth: 200
            }
            Label { text: vizIntensity.value.toFixed(2) }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Glow:")
            enabled: audioVisualization.checked
            Slider {
                id: vizGlowRadius
                from: 0
                to: 150
                stepSize: 5
                Layout.preferredWidth: 200
            }
            Label { text: Math.round(vizGlowRadius.value) }
        }

        CheckBox {
            id: vizMotionTrail
            text: i18n("Vertical motion blur (streak style)")
            enabled: audioVisualization.checked
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Trail length:")
            enabled: audioVisualization.checked && vizMotionTrail.checked
            Slider {
                id: vizTrailLength
                from: 0
                to: 400
                stepSize: 10
                Layout.preferredWidth: 200
            }
            Label { text: Math.round(vizTrailLength.value) }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Streak softness:")
            enabled: audioVisualization.checked && vizMotionTrail.checked
            Slider {
                id: vizStreakSoften
                from: 0
                to: 100
                stepSize: 2
                Layout.preferredWidth: 200
            }
            Label { text: Math.round(vizStreakSoften.value) }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Vertical offset:")
            enabled: audioVisualization.checked
            Slider {
                id: vizOffsetY
                from: -80
                to: 80
                stepSize: 5
                Layout.preferredWidth: 200
            }
            Label { text: Math.round(vizOffsetY.value) + " px" }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Size scale:")
            enabled: audioVisualization.checked
            Slider {
                id: vizScale
                from: 0.4
                to: 1.5
                stepSize: 0.05
                Layout.preferredWidth: 200
            }
            Label { text: vizScale.value.toFixed(2) + "x" }
        }

        ComboBox {
            id: vizCapHueMode
            Kirigami.FormData.label: i18n("Peak cap tint:")
            enabled: audioVisualization.checked
            model: [
                i18n("Fixed shift (-18°)"),
                i18n("Away from green")
            ]
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Cap size:")
            enabled: audioVisualization.checked
            Slider {
                id: vizCapSize
                from: 0.05
                to: 0.6
                stepSize: 0.05
                Layout.preferredWidth: 200
            }
            Label { text: Math.round(vizCapSize.value * 100) + "%" }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Text scrolling"
        }

        SpinBox {
            id: maxSongWidthInPanel
            from: 0
            to: 1000
            Kirigami.FormData.label: i18n("Panel song max width:")
        }

        Slider {
            id: textScrollingSpeed
            from: 1
            to: 10
            stepSize: 1
            Kirigami.FormData.label: i18n("Text scrolling speed:")
        }

        CheckBox {
            id: separateText
            text: i18n("Display title and artist in separate lines")
            Kirigami.FormData.label: i18n("Separate text:")
        }

        ColumnLayout {
            id: scrollingBehaviourRadio
            property int value: ScrollingText.OverflowBehaviour.AlwaysScroll

            Kirigami.FormData.label: i18n("Scrolling behaviour when song text overflows:")
            RadioButton {
                text: i18n("Always scroll")
                checked: scrollingBehaviourRadio.value == ScrollingText.OverflowBehaviour.AlwaysScroll
                onCheckedChanged: () => {
                    if (checked) {
                        scrollingBehaviourRadio.value = ScrollingText.OverflowBehaviour.AlwaysScroll
                    }
                }
            }
            RadioButton {
                text: i18n("Scroll only on mouse over")
                checked: scrollingBehaviourRadio.value == ScrollingText.OverflowBehaviour.ScrollOnMouseOver
                onCheckedChanged: () => {
                    if (checked) {
                        scrollingBehaviourRadio.value = ScrollingText.OverflowBehaviour.ScrollOnMouseOver
                    }
                }
            }
            RadioButton {
                text: i18n("Always scroll except on mouse over")
                checked: scrollingBehaviourRadio.value == ScrollingText.OverflowBehaviour.StopScrollOnMouseOver
                onCheckedChanged: () => {
                    if (checked) {
                        scrollingBehaviourRadio.value = ScrollingText.OverflowBehaviour.StopScrollOnMouseOver
                    }
                }
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Music controls"
        }
        CheckBox {
            id: commandsInPanel
            text: i18n("Show music controls in the panel (play/pause/previous/next)")
            Kirigami.FormData.label: i18n("Show controls:")
        }
    }

    QtDialogs.FontDialog {
        id: fontDialog
        title: i18n("Choose a Font")
        modality: Qt.WindowModal
        parentWindow: configPage.Window.window
        property font fontChosen: Qt.font()
        onAccepted: {
            fontChosen = selectedFont
        }
    }

}
