import QtQuick
import QtQuick.Layouts
import qs.sdk

SettingsCard {
    id: root

    property var moduleTab: null
    readonly property real sf: plugin ? plugin.s(1) : 1
    readonly property string selected: moduleTab && moduleTab.selectedModule !== undefined ? String(moduleTab.selectedModule) : ""
    readonly property bool isWledSelected: plugin !== null && selected.indexOf(plugin.id) >= 0

    function _findModuleTab() {
        let cur = root.parent;
        while (cur) {
            if (cur.selectedModule !== undefined) return cur;
            cur = cur.parent;
        }
        return null;
    }

    Component.onCompleted: moduleTab = _findModuleTab()
    onActiveChanged: if (!moduleTab) moduleTab = _findModuleTab()
    onParentChanged: if (!moduleTab) moduleTab = _findModuleTab()

    visible: isWledSelected
    Layout.fillWidth: true

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Math.round(8 * root.sf)

        // Header
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(28 * root.sf)
            spacing: Math.round(8 * root.sf)

            PluginIcon {
                Layout.fillHeight: true
                verticalAlignment: Text.AlignVCenter
                text: "󰌵"
                font.pixelSize: Math.round(16 * root.sf)
                color: root.plugin ? root.plugin.theme.mauve : "#c7d97e"
            }

            PluginText {
                Layout.fillHeight: true
                verticalAlignment: Text.AlignVCenter
                text: "WLED"
                font.pixelSize: Math.round(15 * root.sf)
                font.bold: true
            }

            Item { Layout.fillWidth: true }
        }

        // Bar display mode
        Item {
            Layout.fillWidth: true
            implicitHeight: Math.round(36 * root.sf)

            PluginText {
                anchors.left: parent.left
                anchors.right: modeDropdown.left
                anchors.rightMargin: Math.round(12 * root.sf)
                anchors.verticalCenter: parent.verticalCenter
                text: root.plugin ? root.plugin.t("set_bar_mode", "Bar module display") : "Bar module display"
                font.pixelSize: Math.round(13 * root.sf)
                elide: Text.ElideRight
            }

            PluginDropdown {
                id: modeDropdown
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                plugin: root.plugin
                settingKey: "barDisplayMode"
                defaultValue: "dots"
                options: [
                    root.plugin ? root.plugin.t("mode_dots", "Icon + color dots") : "Icon + color dots",
                    root.plugin ? root.plugin.t("mode_icon", "Icon only") : "Icon only"
                ]
                values: ["dots", "icon"]
                implicitWidth: Math.round(210 * root.sf)
            }
        }

        // Independent % toggle
        Item {
            Layout.fillWidth: true
            implicitHeight: Math.round(36 * root.sf)

            PluginText {
                anchors.left: parent.left
                anchors.right: pctSwitch.left
                anchors.rightMargin: Math.round(12 * root.sf)
                anchors.verticalCenter: parent.verticalCenter
                text: root.plugin ? root.plugin.t("set_percent", "Show brightness % in the bar") : "Show brightness % in the bar"
                font.pixelSize: Math.round(13 * root.sf)
                elide: Text.ElideRight
            }

            PluginSwitch {
                id: pctSwitch
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                plugin: root.plugin
                settingKey: "showPercentInBar"
                defaultValue: true
            }
        }

        // Scroll brightness step
        Item {
            Layout.fillWidth: true
            implicitHeight: Math.round(36 * root.sf)

            PluginText {
                anchors.left: parent.left
                anchors.right: stepDropdown.left
                anchors.rightMargin: Math.round(12 * root.sf)
                anchors.verticalCenter: parent.verticalCenter
                text: root.plugin ? root.plugin.t("set_scroll_step", "Scroll brightness step") : "Scroll brightness step"
                font.pixelSize: Math.round(13 * root.sf)
                elide: Text.ElideRight
            }

            PluginDropdown {
                id: stepDropdown
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                plugin: root.plugin
                settingKey: "scrollStep"
                defaultValue: "5"
                options: ["2%", "5%", "10%", "15%"]
                values: ["2", "5", "10", "15"]
                implicitWidth: Math.round(100 * root.sf)
            }
        }

        // Auto-discover mDNS
        Item {
            Layout.fillWidth: true
            implicitHeight: Math.round(36 * root.sf)

            PluginText {
                anchors.left: parent.left
                anchors.right: mdnsSwitch.left
                anchors.rightMargin: Math.round(12 * root.sf)
                anchors.verticalCenter: parent.verticalCenter
                text: root.plugin ? root.plugin.t("set_autodiscover", "Auto-discover WLED via mDNS (_wled._tcp)") : "Auto-discover WLED via mDNS (_wled._tcp)"
                font.pixelSize: Math.round(13 * root.sf)
                elide: Text.ElideRight
            }

            PluginSwitch {
                id: mdnsSwitch
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                plugin: root.plugin
                settingKey: "autoDiscover"
                defaultValue: true
            }
        }
    }
}
