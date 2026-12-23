import QtQuick
import "lib/windows.js" as Windows

// Decides whether a lazily created window stays loaded. Bind `keep` to a
// Loader's `active`: it is true while `open` or `closing`, and for `lingerMs`
// after both turn false, so exit animations and pending callbacks finish
// before the window is destroyed. A window that reopens in the meantime
// cancels the linger.
Item {
  id: root

  property bool open: false
  property bool closing: false
  property int lingerMs: 0

  // Updated by hand, not bound: a binding on `open` would turn false before
  // the handler starts the linger, and the Loader would destroy the window.
  property bool keep: false
  property bool lingering: false

  visible: false

  function settle(): void {
    if (root.open || root.closing) {
      root.lingering = false;
      timer.stop();
    } else if (root.keep && !root.lingering) {
      const ms = Windows.lingerMs(root.lingerMs);
      if (ms > 0) {
        root.lingering = true;
        timer.interval = ms;
        timer.restart();
      }
    }
    root.keep = Windows.shouldKeepWindow(root.open, root.closing, root.lingering);
  }

  onOpenChanged: settle()
  onClosingChanged: settle()
  Component.onCompleted: settle()

  Timer {
    id: timer

    repeat: false
    onTriggered: {
      root.lingering = false;
      root.keep = Windows.shouldKeepWindow(root.open, root.closing, root.lingering);
    }
  }
}
