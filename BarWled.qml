import QtQuick
import Quickshell
import qs as Shell
import qs.sdk

BarFace {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property string displayMode: plugin ? String(plugin.setting("barDisplayMode", "dots")) : "dots"
    readonly property bool showPercent: plugin ? plugin.setting("showPercentInBar", true) === true : true
    readonly property bool showDots: displayMode === "dots" || displayMode === "both"
    readonly property bool anyOn: isPreview ? true : (main ? main.anyOn : false)
    readonly property int pct: isPreview ? 80 : (main ? main.avgBrightness : 0)
    readonly property var barLamps: isPreview
        ? [
            { online: true, on: true, rgb: [199, 217, 126] },
            { online: true, on: true, rgb: [88, 213, 229] },
            { online: true, on: false, rgb: [99, 105, 94] }
          ]
        : (main ? main.lamps : [])

    readonly property color iconColor: anyOn
        ? (plugin ? plugin.theme.mauve : "#c7d97e")
        : (plugin ? plugin.theme.overlay1 : "#737a6e")

    onClicked: {
        hoverMenu.hide();
        root.togglePopup("wled");
    }
    onRightClicked: if (main) main.toggleAll()
    onMiddleClicked: if (main) main.refreshAll()
    onScrolled: delta => {
        if (main) main.adjustAllBrightness(delta);
    }

    Component.onCompleted: if (!isPreview && main) main.faces++
    Component.onDestruction: {
        hoverMenu.hide();
        if (!isPreview && main) main.faces--;
    }

    Shell.HoverMenuController {
        id: hoverMenu

        function hide() {
            resetHover();
            isVisible = false;
        }
    }

    Item {
        parent: root
        anchors.fill: parent

        HoverHandler {
            enabled: !root.isPreview && root.main !== null
            onHoveredChanged: {
                if (!hovered) {
                    hoverMenu.itemExited();
                    return;
                }
                const point = root.anchorPointFor(root);
                const position = root.barWindow.barPosition;
                Shell.TrayMenuController.hide();
                Shell.PrivacyMenuController.hide();
                hoverMenu.hoveredItems++;
                hoverMenu.place(root.barWindow.screen, point.x, point.y, position === "right", position === "bottom", root.isVertical);
                hoverMenu.isVisible = !root.main.popupShown;
            }
        }
    }

    Connections {
        target: root.main

        function onPopupShownChanged() {
            hoverMenu.hide();
        }
    }

    Connections {
        target: Shell.TrayMenuController

        function onIsVisibleChanged() {
            if (Shell.TrayMenuController.isVisible) hoverMenu.hide();
        }
    }

    Connections {
        target: Shell.PrivacyMenuController

        function onIsVisibleChanged() {
            if (Shell.PrivacyMenuController.isVisible) hoverMenu.hide();
        }
    }

    Connections {
        target: root.isPreview ? null : root.barWindow

        function onBarPositionChanged() {
            hoverMenu.hide();
        }

        function onIsRevealedChanged() {
            if (!root.barWindow.isRevealed) hoverMenu.hide();
        }
    }

    LazyLoader {
        active: !root.isPreview && root.main !== null && root.barWindow !== null

        WledPopout {
            plugin: root.plugin
            controller: hoverMenu
            bar: root.barWindow
            onClicked: {
                hoverMenu.hide();
                root.togglePopup("wled");
            }
        }
    }

    readonly property int visibleItemsCount: 1 + (showDots && barLamps.length > 0 ? 1 : 0) + (showPercent && !isVertical ? 1 : 0)

    Grid {
        id: content

        columns: root.isVertical ? 1 : root.visibleItemsCount
        spacing: root.visibleItemsCount > 1 ? root.s(6) : 0
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        Item {
            width: Math.ceil(bulbIcon.implicitWidth)
            height: Math.ceil(bulbIcon.implicitHeight)

            PluginIcon {
                id: bulbIcon
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -Math.round(root.s(1))
                text: "󰌵"
                font.pixelSize: root.s(15)
                color: root.iconColor
            }

            Rectangle {
                visible: !root.anyOn
                anchors.centerIn: bulbIcon
                width: root.s(15)
                height: Math.max(1.5, root.s(1.8))
                radius: height / 2
                rotation: -45
                color: root.iconColor
            }
        }

        Grid {
            visible: root.showDots && root.barLamps.length > 0
            columns: root.isVertical ? 1 : Math.min(6, root.barLamps.length)
            spacing: root.s(3)
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter

            Repeater {
                model: root.barLamps.slice(0, 6)

                Rectangle {
                    required property var modelData
                    width: root.s(6)
                    height: width
                    radius: width / 2
                    color: {
                        if (!modelData.online) return root.plugin ? root.plugin.theme.overlay1 : "#63695e";
                        if (!modelData.on) return root.plugin ? root.plugin.theme.surface2 : "#4b5146";
                        return root.main ? root.main.rgbHex(modelData.rgb) : "#c7d97e";
                    }
                }
            }
        }

        PluginText {
            visible: root.showPercent && !root.isVertical
            text: root.anyOn ? root.pct + "%" : (root.plugin ? root.plugin.t("off", "Off") : "Off")
            font.pixelSize: root.s(12)
            font.bold: true
            color: root.anyOn
                ? (root.plugin ? root.plugin.theme.text : "#eef1ea")
                : (root.plugin ? root.plugin.theme.subtext0 : "#9ca396")
        }
    }
}
