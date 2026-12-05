import QtQuick 2.15
import QtQml.Models 2.3
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.plasma5support as P5Support

QtObject {
    id: root

    // ---- Player selection
    //
    // allowedSources is an allowlist of players, matched (case-insensitively,
    // ignoring paths and ".desktop") against a player's desktop entry, its
    // identity, or the last part of a reverse-DNS desktop entry
    // ("org.fooyin.fooyin" -> "fooyin"). Empty, or containing "any", allows
    // every player.
    //
    // Among allowed players the widget stays on the one it has and switches
    // only when another allowed player goes from not-playing to Playing (you
    // resumed it), or when a newly opened allowed player is already playing.
    // A browser tab stuck in a stale "Playing" state can't keep stealing it.
    // Nothing here writes back to the configuration.
    property var allowedSources: []

    // allowedSites narrows browser media (Plasma Browser Integration players,
    // or any player whose track URL is a web page) to these websites, matched
    // on the page's host ("music.youtube.com", or "youtube.com" for all of
    // its subdomains). Empty: any website. Page URLs come from
    // scripts/mpris_metadata.py, as Plasma's model doesn't expose them.
    property var allowedSites: []

    property var mpris2Model: Mpris.Mpris2Model {
        onRowsInserted: (parent, first, last) => {
            for (let i = first; i <= last; i++) {
                const p = root.containerAt(i)
                if (!p)
                    continue
                const key = String(p)
                const known = key in root._lastStatus
                root._lastStatus[key] = p.playbackStatus
                if (root._seeded && !known && p.playbackStatus === Mpris.PlaybackStatus.Playing
                        && root.isAllowed(p))
                    root.switchToPlayer(p)
            }
            root.ensureValidCurrent()
        }
        onRowsRemoved: root.ensureValidCurrent()
        onDataChanged: root.scanTransitions()
    }

    onAllowedSourcesChanged: ensureValidCurrent()
    onAllowedSitesChanged: {
        refreshPageUrls()
        ensureValidCurrent()
    }

    // ---- Websites
    property var _pageUrls: ({})        // urlKey -> page URL, per player
    property var _pendingResume: []     // players whose resume waited on a URL
    property string _urlSignature: ""

    function urlKey(desktopEntry, identity) {
        return normalizeName(desktopEntry) + "|" + normalizeName(identity)
    }
    function pageUrlOf(player) {
        return player ? (_pageUrls[urlKey(player.desktopEntry, player.identity)] || "") : ""
    }
    function normalizeSite(site) {
        let s = String(site || "").toLowerCase().trim()
        s = s.replace(/^[a-z][a-z0-9+.-]*:\/\//, "")
        s = s.split(/[\/?#]/)[0].split(":")[0]
        return s.replace(/^www\./, "")
    }
    readonly property var siteList: (allowedSites || []).map(normalizeSite).filter(s => s)
    function isBrowserMedia(player) {
        return (player.kdePid || 0) > 0 || /^https?:/i.test(pageUrlOf(player))
    }
    function siteAllowed(player) {
        if (siteList.length === 0 || !isBrowserMedia(player))
            return true
        const host = normalizeSite(pageUrlOf(player))
        if (!host)
            return false    // page not known yet: wait rather than let it in
        return siteList.some(site => host === site || host.endsWith("." + site))
    }

    // Re-query page URLs when any player's title or state changes (only
    // while a website list is set).
    function refreshPageUrls() {
        if (siteList.length === 0)
            return
        const signature = playerRows().map(r => [r.player.identity, r.player.track,
                                                 r.player.playbackStatus].join("\u0001")).join("\u0002")
        if (signature === _urlSignature)
            return
        _urlSignature = signature
        metadataRefreshTimer.restart()
    }

    function applyPageUrls(players) {
        const urls = {}
        for (const candidate of players)
            urls[urlKey(candidate.desktopEntry, candidate.identity)] = candidate.url || ""
        _pageUrls = urls
        // A resume that was blocked only because its page wasn't known yet.
        const pending = _pendingResume
        _pendingResume = []
        for (const r of playerRows()) {
            if (pending.indexOf(String(r.player)) >= 0
                    && r.player.playbackStatus === Mpris.PlaybackStatus.Playing && isAllowed(r.player)) {
                switchToPlayer(r.player)
                break
            }
        }
        ensureValidCurrent()
    }

    function normalizeName(name) {
        let s = String(name || "").toLowerCase().trim()
        if (s.endsWith(".desktop"))
            s = s.slice(0, -8)
        const slash = s.lastIndexOf("/")
        if (slash >= 0)
            s = s.slice(slash + 1)
        return s
    }

    // Names a player can be allowed (and its audio found) by.
    function namesOf(player) {
        if (!player)
            return []
        const entry = normalizeName(player.desktopEntry)
        const identity = normalizeName(player.identity)
        const names = [entry, identity]
        if (entry.indexOf(".") >= 0)
            names.push(entry.split(".").pop())
        return names.filter((n, i) => n && names.indexOf(n) === i)
    }

    function isAllowed(player) {
        if (!player)
            return false
        const list = (allowedSources || []).map(normalizeName).filter(n => n)
        if (list.length > 0 && list.indexOf("any") < 0) {
            const names = namesOf(player)
            if (!list.some(n => names.indexOf(n) >= 0))
                return false
        }
        return siteAllowed(player)
    }

    function containerAt(i) {
        return mpris2Model.data(mpris2Model.index(i, 0), Qt.UserRole + 1)
    }

    // The real player rows. Whenever players exist, row 0 is Plasma's
    // multiplexer: it hands out whichever container Plasma considers active,
    // which can be one Plasma otherwise hides (a browser's native MPRIS player
    // shadowed by Plasma Browser Integration, carrying no page URL). So it is
    // skipped, and any container repeated across rows is listed once.
    function playerRows() {
        const rows = []
        const count = mpris2Model.rowCount()
        const first = count >= 2 ? 1 : 0
        for (let i = first; i < count; i++) {
            const p = containerAt(i)
            if (p && !rows.some(r => r.player === p))
                rows.push({ index: i, player: p })
        }
        return rows
    }

    function switchToPlayer(player) {
        const row = playerRows().find(r => r.player === player)
        if (row && mpris2Model.currentIndex !== row.index)
            mpris2Model.currentIndex = row.index
    }

    // Keep the current player if it is still open and allowed (pinning it to
    // its own row rather than the multiplexer alias); otherwise pick an
    // allowed one, preferring one that is playing.
    function ensureValidCurrent() {
        const rows = playerRows()
        const current = mpris2Model.currentPlayer
        const currentRow = rows.find(r => r.player === current)
        if (current && currentRow && isAllowed(current)) {
            if (mpris2Model.currentIndex !== currentRow.index)
                mpris2Model.currentIndex = currentRow.index
            return
        }
        const allowed = rows.filter(r => isAllowed(r.player))
        if (allowed.length === 0)
            return
        const playing = allowed.find(r => r.player.playbackStatus === Mpris.PlaybackStatus.Playing)
        const pick = playing || allowed[0]
        if (mpris2Model.currentIndex !== pick.index)
            mpris2Model.currentIndex = pick.index
    }

    // Last seen playbackStatus per player, to tell a fresh resume
    // (not-playing -> Playing) from a player that has been Playing all along.
    property var _lastStatus: ({})
    property bool _seeded: false

    function scanTransitions() {
        for (const r of playerRows()) {
            const key = String(r.player)
            const previous = _lastStatus[key]
            const now = r.player.playbackStatus
            _lastStatus[key] = now
            if (_seeded && previous !== undefined && previous !== Mpris.PlaybackStatus.Playing
                    && now === Mpris.PlaybackStatus.Playing) {
                if (isAllowed(r.player))
                    switchToPlayer(r.player)
                else if (siteList.length > 0 && isBrowserMedia(r.player))
                    _pendingResume = _pendingResume.concat([key])   // its page may have just changed
            }
        }
        refreshPageUrls()
        ensureValidCurrent()
    }

    // After a shell restart the model fills in asynchronously: record every
    // player's state first, so already-playing players aren't mistaken for
    // fresh resumes, then pick.
    property var initTimer: Timer {
        interval: 1000
        running: true
        onTriggered: {
            for (const r of root.playerRows())
                root._lastStatus[String(r.player)] = r.player.playbackStatus
            root._seeded = true
            root.refreshPageUrls()
            root.ensureValidCurrent()
        }
    }

    // Safety net: only recovers a lost or disallowed current player.
    property var checkTimer: Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: root.ensureValidCurrent()
    }

    readonly property bool ready: mpris2Model.currentPlayer ? isAllowed(mpris2Model.currentPlayer) : false

    // For the visualizer: find this player's own audio stream by its process.
    // Browser media from Plasma Browser Integration is registered by its
    // helper process; kdePid is the browser itself, which plays the audio.
    readonly property int pid: ready ? ((mpris2Model.currentPlayer.kdePid || 0) > 0
                                        ? mpris2Model.currentPlayer.kdePid
                                        : (mpris2Model.currentPlayer.instancePid || 0)) : 0
    readonly property var names: ready ? namesOf(mpris2Model.currentPlayer) : []
    readonly property string identity: ready ? mpris2Model.currentPlayer.identity : ""

    readonly property string artists: ready ? mpris2Model.currentPlayer.artist : ""
    readonly property string title: ready ? mpris2Model.currentPlayer.track : ""
    readonly property int playbackStatus: ready ? mpris2Model.currentPlayer.playbackStatus : Mpris.PlaybackStatus.Unknown
    readonly property int shuffle: ready ? mpris2Model.currentPlayer.shuffle : Mpris.ShuffleStatus.Unknown
    readonly property string artUrl: ready ? mpris2Model.currentPlayer.artUrl : ""
    readonly property int loopStatus: ready ? mpris2Model.currentPlayer.loopStatus : Mpris.LoopStatus.Unknown
    readonly property double songPosition: ready ? mpris2Model.currentPlayer.position : 0
    readonly property double songLength: ready ? mpris2Model.currentPlayer.length : 0
    readonly property real volume: ready ? mpris2Model.currentPlayer.volume : 0
    readonly property string desktopEntry: ready ? mpris2Model.currentPlayer.desktopEntry : ""

    property string trackUrl: ""
    property string audioCodec: ""
    property string audioMimeType: ""
    property real audioBitrate: 0
    readonly property bool lossless: isLosslessTrack(trackUrl, audioCodec, audioMimeType, audioBitrate)
    property int metadataRequestSerial: 0

    readonly property bool canGoNext: ready ? mpris2Model.currentPlayer.canGoNext : false
    readonly property bool canGoPrevious: ready ? mpris2Model.currentPlayer.canGoPrevious : false
    readonly property bool canPlay: ready ? mpris2Model.currentPlayer.canPlay : false
    readonly property bool canPause: ready ? mpris2Model.currentPlayer.canPause : false
    readonly property bool canSeek: ready ? mpris2Model.currentPlayer.canSeek : false

    // To know whether Shuffle and Loop can be changed we have to check if the property is defined,
    // unlike the other commands, LoopStatus and Shuffle hasn't a specific propety such as
    // CanPause, CanSeek, etc.
    readonly property bool canChangeShuffle: ready ? mpris2Model.currentPlayer.shuffle != undefined : false
    readonly property bool canChangeLoopStatus: ready ? mpris2Model.currentPlayer.loopStatus != undefined : false

    function trackExtension(url) {
        const cleanUrl = String(url || "").toLowerCase().split(/[?#]/)[0]
        const match = cleanUrl.match(/\.([a-z0-9]+)$/)
        return match ? match[1] : ""
    }

    function matchesAny(value, patterns) {
        const normalized = String(value || "").toLowerCase()
        for (const pattern of patterns) {
            if (pattern.test(normalized)) return true
        }
        return false
    }

    function isLosslessTrack(url, codec, mimeType, bitrate) {
        const format = String(codec || "") + " " + String(mimeType || "")
        const losslessFormat = matchesAny(format, [
            /(^|[^a-z])flac([^a-z]|$)/,
            /(^|[^a-z])alac([^a-z]|$)/,
            /apple lossless/,
            /(^|[^a-z])l?pcm([^a-z]|$)/,
            /monkey'?s audio/,
            /audio\/(x-)?ape([^a-z]|$)/,
            /(^|[^a-z])tta([^a-z]|$)/,
            /(^|[^a-z])tak([^a-z]|$)/,
            /(^|[^a-z])dsd([^a-z]|$)/,
            /(^|[^a-z])dsf([^a-z]|$)/,
            /(^|[^a-z])dff([^a-z]|$)/,
            /audio\/(x-)?wav($|[;\s])/,
            /audio\/(x-)?aiff?($|[;\s])/
        ])
        if (losslessFormat) return true

        const extension = trackExtension(url)
        const losslessExtensions = [
            "flac", "alac", "wav", "wave", "aif", "aiff",
            "ape", "tta", "tak", "dsf", "dff"
        ]
        if (losslessExtensions.includes(extension)) return true

        const explicitlyLossyFormat = matchesAny(format, [
            /(^|[^a-z])mp[23]([^a-z]|$)/,
            /audio\/mpeg/,
            /(^|[^a-z])aac([^a-z]|$)/,
            /(^|[^a-z])vorbis([^a-z]|$)/,
            /(^|[^a-z])opus([^a-z]|$)/,
            /(^|[^a-z])wma([^a-z]|$)/,
            /(^|[^a-z])lossy([^a-z]|$)/
        ])
        const lossyOrAmbiguousExtensions = [
            "mp2", "mp3", "aac", "m4a", "m4b", "ogg", "oga",
            "opus", "wma", "weba", "webm"
        ]
        if (explicitlyLossyFormat || lossyOrAmbiguousExtensions.includes(extension)) return false

        // Some streaming players omit URL/codec details but do publish
        // xesam:audioBitrate. Normalize either bits/s or kbit/s and use a
        // deliberately high threshold to avoid labeling ordinary lossy audio.
        const numericBitrate = Number(bitrate) || 0
        const bitrateKbps = numericBitrate > 100000 ? numericBitrate / 1000 : numericBitrate
        return bitrateKbps >= 900
    }

    function clearFormatMetadata() {
        trackUrl = ""
        audioCodec = ""
        audioMimeType = ""
        audioBitrate = 0
    }

    function applyFormatMetadata(players) {
        let bestMatch = null
        let bestScore = -1

        for (const candidate of players) {
            const titleMatches = root.title && candidate.title === root.title
            const sourceMatches = root.desktopEntry
                                  && candidate.desktopEntry === root.desktopEntry

            if (!titleMatches && !sourceMatches) continue
            if (root.title && candidate.title && !titleMatches) continue

            let score = titleMatches ? 100 : 0
            if (sourceMatches) score += 20
            if (root.artists && candidate.artist
                    && (candidate.artist.includes(root.artists)
                        || root.artists.includes(candidate.artist))) {
                score += 5
            }
            if (candidate.playbackStatus === "Playing"
                    && root.playbackStatus === Mpris.PlaybackStatus.Playing) {
                score += 2
            }

            if (score > bestScore) {
                bestScore = score
                bestMatch = candidate
            }
        }

        if (!bestMatch) {
            clearFormatMetadata()
            return
        }

        trackUrl = bestMatch.url || ""
        audioCodec = bestMatch.codec || ""
        audioMimeType = bestMatch.mimeType || ""
        audioBitrate = Number(bestMatch.audioBitrate) || 0
    }

    // Song changes keep the previous format until the new one is read, so the
    // Lossless badge does not blink off between two lossless songs. A player
    // change clears it at once: that format belongs to another source.
    function scheduleMetadataRefresh(clear) {
        if (clear || !ready || !title)
            clearFormatMetadata()
        if (!ready || !title) {
            return
        }
        metadataRefreshTimer.restart()
    }

    onTitleChanged: scheduleMetadataRefresh(false)
    onReadyChanged: scheduleMetadataRefresh(true)

    property var currentPlayerConnections: Connections {
        target: root.mpris2Model.currentPlayer

        function onMetadataChanged() {
            root.scheduleMetadataRefresh(false)
        }
    }

    property var currentModelConnections: Connections {
        target: root.mpris2Model

        function onCurrentPlayerChanged() {
            root.scheduleMetadataRefresh(true)
        }
    }

    property var metadataRefreshTimer: Timer {
        id: metadataRefreshTimer
        interval: 20  // just coalesces the title + metadata signals of one change
        repeat: false
        onTriggered: metadataSource.query()
    }

    property var metadataSource: P5Support.DataSource {
        id: metadataSource
        engine: "executable"
        connectedSources: []

        function query() {
            const script = Qt.resolvedUrl("../scripts/mpris_metadata.py")
                             .toString().replace(/^file:\/\//, "")
            const serial = ++root.metadataRequestSerial
            connectSource("python3 '" + script + "' " + serial)
        }

        onNewData: (sourceCommand, data) => {
            disconnectSource(sourceCommand)

            const commandSerial = Number(sourceCommand.slice(sourceCommand.lastIndexOf(" ") + 1))
            if (commandSerial !== root.metadataRequestSerial) return
            if (data["exit code"] !== 0 || !data["stdout"]) {
                root.clearFormatMetadata()
                return
            }

            try {
                const players = JSON.parse(data["stdout"])
                root.applyPageUrls(players)
                root.applyFormatMetadata(players)
            } catch (error) {
                console.warn("Could not parse MPRIS format metadata:", error)
                root.clearFormatMetadata()
            }
        }
    }

    function playPause() {
        mpris2Model.currentPlayer?.PlayPause();
    }

    function setPosition(position) {
        mpris2Model.currentPlayer.position = position;
    }

    function next() {
        mpris2Model.currentPlayer?.Next();
    }

    function previous() {
        mpris2Model.currentPlayer?.Previous();
    }

    function updatePosition() {
        mpris2Model.currentPlayer?.updatePosition();
    }

    function setVolume(volume) {
        mpris2Model.currentPlayer.volume = volume
    }

    function setShuffle(shuffle) {
        mpris2Model.currentPlayer.shuffle = shuffle
    }

    function setLoopStatus(loopStatus) {
        mpris2Model.currentPlayer.loopStatus = loopStatus
    }
}
