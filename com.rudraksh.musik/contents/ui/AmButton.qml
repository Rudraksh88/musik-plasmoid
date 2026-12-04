import QtQuick
import QtQuick.Window

// Apple Music style transport button: a vibrant glyph with no chrome. Hover
// lifts the glyph to full opacity, press shrinks it, and a click can nudge it
// sideways (the skip buttons "push" in their direction).
Item {
    id: root

    property url source
    property real iconWidth: 24
    property real iconHeight: 24
    property string level: "primary"
    property bool active: true
    // Pixels the glyph pushes on click (+ right, - left); 0 disables it.
    property real nudge: 0
    readonly property bool hovered: mouseArea.containsMouse
    readonly property bool pressed: mouseArea.pressed

    signal clicked()

    implicitWidth: Math.max(iconWidth, iconHeight) * 1.75
    implicitHeight: implicitWidth

    // Bounce in when the glyph changes (play <-> pause).
    property real popScale: 1
    onSourceChanged: popAnim.restart()
    NumberAnimation {
        id: popAnim
        target: root
        property: "popScale"
        from: 0.72
        to: 1
        duration: 320
        easing.type: Easing.OutBack
        easing.overshoot: 1.6
    }

    property real nudgeX: 0
    SequentialAnimation {
        id: nudgeAnim
        NumberAnimation {
            target: root; property: "nudgeX"; to: root.nudge
            duration: 90; easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root; property: "nudgeX"; to: 0
            duration: 260; easing.type: Easing.OutBack
        }
    }

    AmVibrant {
        id: glyph
        anchors.centerIn: parent
        width: root.iconWidth
        height: root.iconHeight
        level: root.level
        emphasis: root.active ? 1 : 0.35
        lift: root.active && (root.hovered || root.pressed) ? 1 : 0
        scale: (root.pressed ? 0.86 : 1) * root.popScale
        transform: Translate { x: root.nudgeX }

        Behavior on emphasis {
            NumberAnimation { duration: 180 }
        }
        Behavior on lift {
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            enabled: !popAnim.running
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }

        Image {
            anchors.fill: parent
            source: root.source
            sourceSize: Qt.size(Math.ceil(width * glyph.supersample), Math.ceil(height * glyph.supersample))
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            opacity: glyph.inkOpacity
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.active
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.nudge !== 0)
                nudgeAnim.restart()
            root.clicked()
        }
    }
}
