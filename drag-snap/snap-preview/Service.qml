import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons
import qs.Commons as Commons

// Draws what the titlebar plugin announces on Hyprland's event socket:
// "show,<monitor>,x,y,w,h" in the monitor's own coordinates, or "hide".
Item {
  id: root

  property string monitorName: ""
  property rect box: Qt.rect(0, 0, 0, 0)
  property bool shown: false

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name !== "omarchysnap") return
      const parts = String(event.data).split(",")
      if (parts[0] !== "show" || parts.length !== 6) {
        root.shown = false
        return
      }
      const n = parts.slice(2).map(Number)
      if (!n.every(Number.isFinite)) return
      root.monitorName = parts[1]
      root.box = Qt.rect(n[0], n[1], n[2], n[3])
      root.shown = true
    }
  }

  Variants {
    model: Quickshell.screens

    delegate: PanelWindow {
      id: surface
      required property var modelData
      readonly property bool wanted: root.shown && surface.modelData.name === root.monitorName

      screen: surface.modelData
      visible: surface.wanted || outline.opacity > 0
      color: "transparent"
      WlrLayershell.namespace: "omarchy-snap-preview"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      exclusionMode: ExclusionMode.Ignore
      anchors { top: true; bottom: true; left: true; right: true }
      // Never takes the pointer: the drag underneath has to carry on.
      mask: Region {}

      Rectangle {
        id: outline
        x: root.box.x
        y: root.box.y
        width: root.box.width
        height: root.box.height
        radius: 10
        color: Qt.alpha(Commons.Color.accent, 0.18)
        border.width: 2
        border.color: Commons.Color.accent
        opacity: surface.wanted ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Style.duration(surface.wanted ? 160 : 100); easing.type: Easing.OutCubic } }
      }
    }
  }
}
