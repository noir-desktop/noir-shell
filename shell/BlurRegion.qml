import QtQuick
import Quickshell
import "lib/blur.js" as BlurLogic

// Binds a Quickshell Region to a rounded plate item for compositor blur.
//
// The rectangle is computed in window coordinates from the plate and every
// ancestor, not handed to the compositor as an item region. A plate inside a
// full-screen overlay (centered with anchors, sized after the surface is
// configured) kept the rectangle it had before the final layout, and the
// blur then sat misaligned behind the painted card: two backgrounds.
Region {
  id: root

  property Item plate: null
  property real cornerRadius: Config.frameRadius
  property bool active: root.plate !== null
    && root.plate.visible
    && root.plate.opacity > 0.05
    && root.plate.width > 0
    && root.plate.height > 0

  readonly property var rect: root.computeRect()

  function computeRect(): var {
    const none = { x: 0, y: 0, width: 0, height: 0 };
    const plate = root.plate;
    if (!root.active || !plate) {
      return none;
    }
    // Reading the plate and its ancestors makes the binding follow every move and resize.
    let node = plate;
    while (node) {
      void (node.x + node.y + node.width + node.height + node.scale + node.rotation);
      node = node.parent;
    }
    // Map both corners so an entry animation (scale about the item's
    // transform origin) moves and sizes the blur with the painted plate.
    const origin = plate.mapToItem(null, 0, 0);
    const corner = plate.mapToItem(null, plate.width, plate.height);
    return {
      x: Math.round(origin.x),
      y: Math.round(origin.y),
      width: Math.round(corner.x - origin.x),
      height: Math.round(corner.y - origin.y)
    };
  }

  x: root.rect.x
  y: root.rect.y
  width: root.rect.width
  height: root.rect.height
  radius: BlurLogic.clampRadius(root.cornerRadius, root.rect.width, root.rect.height)
}
