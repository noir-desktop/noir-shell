import QtQuick
import Quickshell
import "lib/blur.js" as BlurLogic

// Binds a Quickshell Region to a rounded plate item for compositor blur.
Region {
  id: root

  property Item plate: null
  property real cornerRadius: Config.frameRadius
  property bool active: root.plate !== null
    && root.plate.visible
    && root.plate.opacity > 0.05
    && root.plate.width > 0
    && root.plate.height > 0

  item: root.active && root.plate ? root.plate : null
  radius: root.active && root.plate
    ? BlurLogic.clampRadius(root.cornerRadius, root.plate.width, root.plate.height)
    : 0
}
