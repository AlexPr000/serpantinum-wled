import QtQuick

Item {
    id: root

    property bool checked: false
    property color accentColor: "#c7d97e"
    property color offColor: "#3a3f36"
    property color handleOnColor: "#1a1d18"
    property color handleOffColor: "#cfd5c8"
    property real scaleFactor: 1.0

    signal toggled()

    implicitWidth: Math.round(30 * scaleFactor)
    implicitHeight: Math.round(17 * scaleFactor)

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? root.accentColor : root.offColor

        Behavior on color { ColorAnimation { duration: 130 } }

        Rectangle {
            width: Math.round(13 * root.scaleFactor)
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? parent.width - width - Math.round(2 * root.scaleFactor) : Math.round(2 * root.scaleFactor)
            color: root.checked ? root.handleOnColor : root.handleOffColor

            Behavior on x { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 130 } }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
