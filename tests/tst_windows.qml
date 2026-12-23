import QtQuick
import QtTest
import "../shell/lib/windows.js" as Windows

TestCase {
  name: "WindowsLogic"

  function test_keepWhileOpen() {
    compare(Windows.shouldKeepWindow(true, false, false), true);
  }

  function test_keepWhileClosing() {
    compare(Windows.shouldKeepWindow(false, true, false), true);
  }

  function test_keepWhileLingering() {
    compare(Windows.shouldKeepWindow(false, false, true), true);
  }

  function test_dropWhenIdle() {
    compare(Windows.shouldKeepWindow(false, false, false), false);
  }

  function test_nonBooleanInputsDrop() {
    compare(Windows.shouldKeepWindow(undefined, null, 0), false);
    compare(Windows.shouldKeepWindow("true", 1, "yes"), false);
  }

  function test_lingerMsClamps() {
    compare(Windows.lingerMs(-5), 0);
    compare(Windows.lingerMs(undefined), 0);
    compare(Windows.lingerMs(120.7), 121);
    compare(Windows.lingerMs(99999), 5000);
  }
}
