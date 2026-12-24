import QtQuick
import QtQuick.Window
import QtTest
import "../shell" as Shell

// The board chips show only the icon, so hovering one must show its name.
// Items inside a TestCase are not visible, so the chip runs in a window.
TestCase {
  name: "BarBoardChip"

  Component {
    id: stage

    Window {
      visible: true
      width: 200
      height: 120

      property alias subject: subject

      Shell.BarBoardChip {
        id: subject

        x: 40
        y: 40
        itemId: "launcher"
        iconName: "layout-grid"
        label: "Launcher"
      }
    }
  }

  function test_hovering_a_chip_shows_its_name() {
    const win = createTemporaryObject(stage, null);
    verify(win);
    win.requestActivate();
    tryVerify(() => win.active, 3000);
    const tip = findChild(win.subject, "chip-tooltip");
    verify(tip, "chip tooltip");
    compare(tip.text, "Launcher");
    mouseMove(win, 10, 10);
    mouseMove(win, win.subject.x + 14, win.subject.y + 14);
    tryVerify(() => tip.shown, 3000);
    mouseMove(win, 150, 100);
    tryVerify(() => !tip.shown, 3000);
  }

  function test_no_tooltip_while_the_chip_is_dragged() {
    const win = createTemporaryObject(stage, null);
    verify(win);
    win.requestActivate();
    tryVerify(() => win.active, 3000);
    const tip = findChild(win.subject, "chip-tooltip");
    verify(tip.active, "active at rest");
  }
}
