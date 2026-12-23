import QtQuick
import QtTest
import "../shell"

TestCase {
  name: "WindowGate"
  when: windowShown

  Component { id: gateC; WindowGate {} }

  function test_lingerThenDrop() {
    const g = createTemporaryObject(gateC, this, { lingerMs: 60 });
    compare(g.keep, false);
    g.open = true;
    compare(g.keep, true);
    g.open = false;
    compare(g.keep, true);
    tryCompare(g, "keep", false, 500);
  }

  function test_reopenCancelsLinger() {
    const g = createTemporaryObject(gateC, this, { lingerMs: 80 });
    g.open = true; g.open = false;
    compare(g.keep, true);
    g.open = true;
    wait(150);
    compare(g.keep, true);
  }

  function test_noLingerDropsAtOnce() {
    const g = createTemporaryObject(gateC, this, { lingerMs: 0 });
    g.open = true; g.open = false;
    compare(g.keep, false);
  }
}
