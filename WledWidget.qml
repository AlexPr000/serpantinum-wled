import QtQuick
import QtQuick.Layouts
import qs.sdk
import "components"

Widget {
    id: root

    minWidth: 230
    minHeight: 110
    maxWidth: 640
    maxHeight: 600

    readonly property var main: plugin ? plugin.main : null
    readonly property real sf: plugin ? plugin.s(1) : 1
    readonly property var previewLamps: [
        { ip: "preview-1", name: "Desk Strip", source: "manual", online: true, on: true, bri: 85, lastBri: 85, rgb: [199, 217, 126], hue: 72, presetId: -1, presets: [], presetsLoaded: true },
        { ip: "preview-2", name: "Floor Lamp", source: "manual", online: true, on: false, bri: 0, lastBri: 100, rgb: [255, 214, 150], hue: 38, presetId: -1, presets: [], presetsLoaded: true }
    ]
    readonly property var displayLamps: previewMode ? previewLamps : (main ? main.lamps : [])
    readonly property bool displayAnyOn: previewMode ? true : (main ? main.anyOn : false)

    Component.onCompleted: {
        if (!previewMode && main) main.faces++;
    }
    Component.onDestruction: {
        if (!previewMode && main) main.faces--;
    }

    PluginCard {
        anchors.fill: parent
        baseColor: root.plugin ? Qt.alpha(root.plugin.theme.base, 0.78) : Qt.rgba(0.11, 0.12, 0.10, 0.78)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(10 * root.sf)
            spacing: Math.round(7 * root.sf)

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.sf)

                PluginIcon {
                    text: "󰌵"
                    font.pixelSize: Math.round(15 * root.sf)
                    color: root.displayAnyOn
                        ? (root.plugin ? root.plugin.theme.mauve : "#c7d97e")
                        : (root.plugin ? root.plugin.theme.subtext0 : "#a9b0a1")
                }

                PluginText {
                    text: "WLED"
                    font.pixelSize: Math.round(13 * root.sf)
                    font.bold: true
                    color: root.plugin ? root.plugin.theme.text : "#eef1ea"
                }

                PluginText {
                    visible: root.displayAnyOn && !root.previewMode && root.main !== null
                    text: root.main ? root.main.avgBrightness + "%" : ""
                    font.pixelSize: Math.round(11 * root.sf)
                    color: root.plugin ? root.plugin.theme.subtext0 : "#9ca396"
                }

                Item { Layout.fillWidth: true }

                PluginIconButton {
                    visible: !root.previewMode
                    size: Math.round(22 * root.sf)
                    iconFontSize: Math.round(12 * root.sf)
                    icon: root.main && root.main.discovering ? "󰑐" : "󰑓"
                    accentColor: root.plugin ? root.plugin.theme.surface1 : "#2d322a"
                    onClicked: {
                        if (!root.main) return;
                        root.main.refreshAll();
                        root.main.discoverMdns();
                    }
                }

                ToggleSwitch {
                    scaleFactor: root.sf
                    checked: root.displayAnyOn
                    accentColor: root.plugin ? root.plugin.theme.mauve : "#c7d97e"
                    offColor: root.plugin ? root.plugin.theme.surface1 : "#3a3f36"
                    handleOnColor: root.plugin ? root.plugin.theme.crust : "#1a1d18"
                    handleOffColor: root.plugin ? root.plugin.theme.text : "#cfd5c8"
                    onToggled: if (!root.previewMode && root.main) root.main.toggleAll()
                }
            }

            // Lamps list
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.displayLamps.length > 0
                clip: true
                contentWidth: width
                contentHeight: widgetLampCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                interactive: !root.editing && !root.previewMode

                Column {
                    id: widgetLampCol
                    width: parent.width
                    spacing: Math.round(5 * root.sf)

                    Repeater {
                        model: root.previewMode ? root.previewLamps : (root.main ? root.main.lampIps : [])

                        LampRow {
                            required property var modelData
                            required property int index
                            width: widgetLampCol.width
                            plugin: root.plugin
                            main: root.previewMode ? null : root.main
                            lampIp: root.previewMode ? modelData.ip : String(modelData)
                            lamp: root.previewMode
                                ? modelData
                                : (root.main && root.main.lampMap[String(modelData)] ? root.main.lampMap[String(modelData)] : null)
                            expanded: !root.previewMode && root.main !== null && root.main.expandedIp === String(modelData)
                            rowIndex: index
                            rowCount: root.previewMode ? root.previewLamps.length : (root.main ? root.main.lampIps.length : 0)
                        }
                    }
                }
            }

            // Empty state
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !root.previewMode && root.displayLamps.length === 0

                PluginText {
                    anchors.centerIn: parent
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: root.main && root.main.discovering
                        ? (root.plugin ? root.plugin.t("searching", "Searching for WLED lamps…") : "Searching…")
                        : (root.plugin ? root.plugin.t("no_lamps_widget", "No WLED lamps. Add an IP in the bar popup.") : "No WLED lamps.")
                    font.pixelSize: Math.round(11 * root.sf)
                    color: root.plugin ? root.plugin.theme.subtext0 : "#9ca396"
                }
            }

            // Restore hidden mDNS lamps link when any are hidden
            PluginText {
                visible: !root.previewMode && root.main !== null && root.main.hiddenIps.length > 0
                Layout.alignment: Qt.AlignHCenter
                text: (root.plugin ? root.plugin.t("restore_hidden", "Show hidden ({n})") : "Show hidden ({n})")
                    .replace("{n}", String(root.main ? root.main.hiddenIps.length : 0))
                font.pixelSize: Math.round(10 * root.sf)
                color: root.plugin ? root.plugin.theme.subtext0 : "#9ca396"

                MouseArea {
                    anchors.fill: parent
                    enabled: !root.editing && !root.previewMode
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.main) root.main.restoreHiddenLamps()
                }
            }

            // Sleep timer bar
            SleepTimerBar {
                Layout.fillWidth: true
                plugin: root.plugin
                main: root.main
                previewMode: root.previewMode
                editing: root.editing
            }
        }
    }
}
