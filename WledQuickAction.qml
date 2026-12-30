import QtQuick
import QtQuick.Layouts
import qs.sdk
import "components"

QuickActionTab {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property real sf: plugin ? plugin.s(1) : 1
    property bool _counted: false

    function _syncWatched() {
        if (!main) return;
        if (active && !_counted) {
            _counted = true;
            main.faces++;
            main.refreshAll();
        } else if (!active && _counted) {
            _counted = false;
            main.faces--;
        }
    }

    onActiveChanged: _syncWatched()
    Component.onCompleted: _syncWatched()
    Component.onDestruction: {
        if (_counted && main) main.faces--;
        _counted = false;
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(12 * root.sf)
        spacing: Math.round(8 * root.sf)

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(8 * root.sf)

            PluginIcon {
                text: "󰌵"
                font.pixelSize: Math.round(16 * root.sf)
                color: root.main && root.main.anyOn
                    ? (root.plugin ? root.plugin.theme.mauve : "#c7d97e")
                    : (root.plugin ? root.plugin.theme.subtext0 : "#a9b0a1")
            }

            PluginText {
                text: "WLED"
                font.pixelSize: Math.round(15 * root.sf)
                font.bold: true
            }

            PluginText {
                visible: root.main !== null && root.main.wsOnlineCount > 0
                text: "WS " + (root.main ? root.main.wsOnlineCount : 0)
                font.pixelSize: Math.round(10 * root.sf)
                color: root.plugin ? root.plugin.theme.mauve : "#c7d97e"
            }

            Item { Layout.fillWidth: true }

            PluginIconButton {
                size: Math.round(24 * root.sf)
                iconFontSize: Math.round(13 * root.sf)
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
                checked: root.main ? root.main.anyOn : false
                accentColor: root.plugin ? root.plugin.theme.mauve : "#c7d97e"
                offColor: root.plugin ? root.plugin.theme.surface1 : "#3a3f36"
                handleOnColor: root.plugin ? root.plugin.theme.crust : "#1a1d18"
                handleOffColor: root.plugin ? root.plugin.theme.text : "#cfd5c8"
                onToggled: if (root.main) root.main.toggleAll()
            }
        }

        // Master brightness row
        RowLayout {
            visible: root.main !== null && root.main.lamps.length > 1
            Layout.fillWidth: true
            spacing: Math.round(7 * root.sf)

            PluginIcon {
                text: "󰃠"
                font.pixelSize: Math.round(13 * root.sf)
                color: root.main && root.main.anyOn
                    ? (root.plugin ? root.plugin.theme.mauve : "#c7d97e")
                    : (root.plugin ? root.plugin.theme.overlay1 : "#737a6e")
                Layout.alignment: Qt.AlignVCenter
            }

            SlimSlider {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                scaleFactor: root.sf
                from: 1
                to: 100
                value: root.main && root.main.anyOn ? Math.max(1, root.main.masterBri) : 1
                active: root.main !== null && root.main.anyOn
                accentColor: root.plugin ? root.plugin.theme.mauve : "#c7d97e"
                trackColor: root.plugin ? root.plugin.theme.surface1 : "#32372f"
                thumbColor: root.plugin ? root.plugin.theme.text : "#eef4d6"
                thumbBorderColor: root.plugin ? root.plugin.theme.base : "#1c1f1a"
                onValueMoved: val => {
                    if (root.main) root.main.setAllBrightness(val);
                }
            }

            PluginText {
                Layout.preferredWidth: Math.round(32 * root.sf)
                horizontalAlignment: Text.AlignRight
                text: root.main && root.main.anyOn ? root.main.masterBri + "%" : "0%"
                font.pixelSize: Math.round(11 * root.sf)
                font.bold: true
                color: root.plugin ? root.plugin.theme.subtext0 : "#cdd3c5"
            }
        }

        // Lamp list
        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.main !== null && root.main.lamps.length > 0
            clip: true
            contentWidth: width
            contentHeight: qaLampCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: qaLampCol
                width: parent.width
                spacing: Math.round(6 * root.sf)

                Repeater {
                    model: root.main ? root.main.lampIps : []

                    LampRow {
                        required property string modelData
                        required property int index
                        width: qaLampCol.width
                        plugin: root.plugin
                        main: root.main
                        lampIp: modelData
                        lamp: root.main && root.main.lampMap[modelData] ? root.main.lampMap[modelData] : null
                        expanded: root.main !== null && root.main.expandedIp === modelData
                        rowIndex: index
                        rowCount: root.main ? root.main.lampIps.length : 0
                    }
                }
            }
        }

        // Empty state
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.main !== null && root.main.lamps.length === 0

            PluginText {
                anchors.centerIn: parent
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: root.main && root.main.discovering
                    ? (root.plugin ? root.plugin.t("searching", "Searching for WLED lamps…") : "Searching…")
                    : (root.plugin ? root.plugin.t("no_lamps_widget", "No WLED lamps. Add an IP in the bar popup.") : "No WLED lamps.")
                font.pixelSize: Math.round(12 * root.sf)
                color: root.plugin ? root.plugin.theme.subtext0 : "#9ca396"
            }
        }

        // Restore hidden link
        PluginText {
            visible: root.main !== null && root.main.hiddenIps.length > 0
            Layout.alignment: Qt.AlignHCenter
            text: (root.plugin ? root.plugin.t("restore_hidden", "Show hidden ({n})") : "Show hidden ({n})")
                .replace("{n}", String(root.main ? root.main.hiddenIps.length : 0))
            font.pixelSize: Math.round(10 * root.sf)
            color: root.plugin ? root.plugin.theme.subtext0 : "#9ca396"

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (root.main) root.main.restoreHiddenLamps()
            }
        }

        // Sleep timer bar
        SleepTimerBar {
            Layout.fillWidth: true
            plugin: root.plugin
            main: root.main
        }
    }
}
