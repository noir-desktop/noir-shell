import QtQuick
import QtQuick.Effects

// Lucide SVG icon tinted with a Theme color. Renders nothing and logs one
// warning per missing name.
Item {
  id: root

  property string name: ""
  property color tint: Theme.foreground

  implicitWidth: 16
  implicitHeight: 16

  property bool warned: false
  onNameChanged: warned = false

  Image {
    id: sourceImage

    anchors.fill: parent
    source: root.name ? "icons/" + root.name + ".svg" : ""
    visible: false

    onStatusChanged: {
      if (status === Image.Error && root.name !== "" && !root.warned) {
        root.warned = true;
        console.warn("noir-shell: icon " + root.name + " not found");
      }
    }
  }

  MultiEffect {
    anchors.fill: parent
    source: sourceImage
    brightness: 1.0
    colorization: 1.0
    colorizationColor: root.tint
  }
}
