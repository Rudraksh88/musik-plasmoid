import QtQuick

// Now-playing waveform beside the title: a row of rounded bars that dance
// while playing and settle into dots when paused. Procedural (it does not read
// the visualizer backend), drawn with secondary vibrancy.
AmVibrant {
    id: root

    property bool playing: false
    property bool running: true
    property int bars: 5
    property real barWidth: 2.6
    property real gap: 2.4
    property real maxHeight: 14
    // Centre bars swing higher than the edges.
    readonly property var envelope: [0.55, 0.85, 1.0, 0.8, 0.6]

    level: "secondary"
    width: bars * barWidth + (bars - 1) * gap
    height: maxHeight

    function shuffleHeights() {
        for (let i = 0; i < repeater.count; i++) {
            const bar = repeater.itemAt(i)
            if (!bar)
                continue
            const swing = 0.25 + Math.random() * 0.75
            const env = envelope[i % envelope.length]
            bar.height = Math.max(barWidth, maxHeight * swing * env)
        }
    }

    function settle() {
        for (let i = 0; i < repeater.count; i++) {
            const bar = repeater.itemAt(i)
            if (bar)
                bar.height = barWidth
        }
    }

    onPlayingChanged: playing ? shuffleHeights() : settle()

    Repeater {
        id: repeater
        model: root.bars

        Rectangle {
            x: index * (root.barWidth + root.gap)
            y: (root.height - height) / 2
            width: root.barWidth
            height: root.barWidth
            radius: width / 2
            color: root.ink
            antialiasing: true

            Behavior on height {
                NumberAnimation { duration: 300; easing.type: Easing.InOutSine }
            }
        }
    }

    Timer {
        interval: 300
        repeat: true
        triggeredOnStart: true
        running: root.playing && root.running && root.visible
        onTriggered: root.shuffleHeights()
    }
}
