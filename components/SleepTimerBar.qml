import QtQuick
import QtQuick.Layouts
import qs.sdk

RowLayout {
    id: root

    property var plugin: null
    property var main: null
    property bool previewMode: false
    property bool editing: false

    readonly property real sf: plugin ? plugin.s(1) : 1
    readonly property int sleepSec: previewMode ? 0 : (main ? main.sleepRemainingSec : 0)
    readonly property bool paused: previewMode ? false : (main ? main.sleepPaused : false)
    readonly property color accent: paused
        ? (plugin ? plugin.theme.peach : "#fab387")
        : (plugin ? plugin.theme.mauve : "#c7d97e")

    spacing: Math.round(5 * sf)

    // Idle state: quick timer buttons
    PluginText {
        visible: root.sleepSec === 0
        text: root.plugin ? root.plugin.t("timer", "Timer:") : "Timer:"
        font.pixelSize: Math.round(11 * root.sf)
        color: root.plugin ? root.plugin.theme.overlay1 : "#7b8275"
        Layout.alignment: Qt.AlignVCenter
    }

    Repeater {
        model: root.sleepSec === 0 ? [15, 30, 60] : []

        Rectangle {
            required property int modelData
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(24 * root.sf)
            radius: Math.round(7 * root.sf)
            color: root.plugin ? root.plugin.theme.surface1 : "#2d322a"

            PluginText {
                anchors.centerIn: parent
                text: (root.plugin ? root.plugin.t("min_unit", "{n}m") : "{n}m").replace("{n}", String(modelData))
                font.pixelSize: Math.round(10 * root.sf)
                color: root.plugin ? root.plugin.theme.subtext0 : "#b7beb0"
            }

            MouseArea {
                anchors.fill: parent
                enabled: !root.editing && !root.previewMode
                cursorShape: Qt.PointingHandCursor
                onClicked: if (root.main) root.main.setSleepTimer(modelData)
            }
        }
    }

    // Active state: icon + countdown + Pause/Resume + Reset
    RowLayout {
        visible: root.sleepSec > 0
        Layout.fillWidth: true
        spacing: Math.round(6 * root.sf)

        RowLayout {
            spacing: Math.round(5 * root.sf)
            Layout.alignment: Qt.AlignVCenter

            PluginIcon {
                text: root.paused ? "󰏤" : "󰒲"
                font.pixelSize: Math.round(13 * root.sf)
                color: root.accent
                Layout.alignment: Qt.AlignVCenter
            }

            PluginText {
                text: root.main ? root.main.formatSleepTimer() : ""
                font.pixelSize: Math.round(12 * root.sf)
                font.bold: true
                color: root.accent
                Layout.alignment: Qt.AlignVCenter
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(24 * root.sf)
            radius: Math.round(7 * root.sf)
            color: root.paused
                ? (root.plugin ? root.plugin.theme.mauve : "#c7d97e")
                : (root.plugin ? root.plugin.theme.surface1 : "#2d322a")

            RowLayout {
                anchors.centerIn: parent
                spacing: Math.round(4 * root.sf)

                PluginIcon {
                    text: root.paused ? "󰐊" : "󰏤"
                    font.pixelSize: Math.round(12 * root.sf)
                    color: root.paused
                        ? (root.plugin ? root.plugin.theme.crust : "#1a1d18")
                        : (root.plugin ? root.plugin.theme.text : "#eef1ea")
                }

                PluginText {
                    text: root.paused
                        ? (root.plugin ? root.plugin.t("resume", "Resume") : "Resume")
                        : (root.plugin ? root.plugin.t("pause", "Pause") : "Pause")
                    font.pixelSize: Math.round(10 * root.sf)
                    font.weight: Font.DemiBold
                    color: root.paused
                        ? (root.plugin ? root.plugin.theme.crust : "#1a1d18")
                        : (root.plugin ? root.plugin.theme.text : "#eef1ea")
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: !root.editing && !root.previewMode
                cursorShape: Qt.PointingHandCursor
                onClicked: if (root.main) root.main.toggleSleepPause()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(24 * root.sf)
            radius: Math.round(7 * root.sf)
            color: root.plugin ? Qt.alpha(root.plugin.theme.red, 0.2) : "#4a2525"

            RowLayout {
                anchors.centerIn: parent
                spacing: Math.round(4 * root.sf)

                PluginIcon {
                    text: "󰑓"
                    font.pixelSize: Math.round(12 * root.sf)
                    color: root.plugin ? root.plugin.theme.red : "#f28b82"
                }

                PluginText {
                    text: root.plugin ? root.plugin.t("reset", "Reset") : "Reset"
                    font.pixelSize: Math.round(10 * root.sf)
                    font.weight: Font.DemiBold
                    color: root.plugin ? root.plugin.theme.red : "#f28b82"
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: !root.editing && !root.previewMode
                cursorShape: Qt.PointingHandCursor
                onClicked: if (root.main) root.main.resetSleepTimer()
            }
        }
    }
}
