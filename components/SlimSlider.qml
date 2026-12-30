import QtQuick

Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 100
    property bool hueMode: false
    property bool active: true
    property color accentColor: "#c7d97e"
    property color trackColor: "#32372f"
    property color thumbColor: "#eef4d6"
    property color thumbBorderColor: "#1c1f1a"
    property real scaleFactor: 1.0

    signal valueMoved(real val)

    implicitWidth: Math.round(120 * scaleFactor)
    implicitHeight: Math.round(16 * scaleFactor)

    readonly property real norm: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: Math.round((root.hueMode ? 6 : 5) * root.scaleFactor)
        radius: height / 2
        color: root.trackColor
        gradient: root.hueMode ? hueGradient : null

        Gradient {
            id: hueGradient
            orientation: Gradient.Horizontal
            GradientStop { position: 0.00; color: "#ff4d4d" }
            GradientStop { position: 0.16; color: "#ffbe3b" }
            GradientStop { position: 0.33; color: "#c7d97e" }
            GradientStop { position: 0.50; color: "#3bd6c6" }
            GradientStop { position: 0.66; color: "#4b8bff" }
            GradientStop { position: 0.83; color: "#b066ff" }
            GradientStop { position: 1.00; color: "#ff4d4d" }
        }

        Rectangle {
            visible: !root.hueMode
            width: Math.max(0, track.width * root.norm)
            height: track.height
            radius: track.radius
            color: root.active ? root.accentColor : Qt.alpha(root.accentColor, 0.35)
        }
    }

    Rectangle {
        id: thumb
        width: Math.round(12 * root.scaleFactor)
        height: width
        radius: width / 2
        anchors.verticalCenter: track.verticalCenter
        x: Math.max(0, Math.min(track.width - width, root.norm * (track.width - width)))
        color: root.hueMode ? "#ffffff" : (root.active ? root.thumbColor : "#a9b0a1")
        border.width: Math.max(1, Math.round(1.5 * root.scaleFactor))
        border.color: root.thumbBorderColor
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        preventStealing: true

        function updateFromX(mx) {
            const w = Math.max(1, width);
            const t = Math.max(0, Math.min(1, mx / w));
            const next = root.from + t * (root.to - root.from);
            root.valueMoved(next);
        }

        onPressed: mouse => {
            mouse.accepted = true;
            updateFromX(mouse.x);
        }
        onPositionChanged: mouse => {
            if (pressed || (mouse.buttons & Qt.LeftButton)) updateFromX(mouse.x);
        }
    }
}
