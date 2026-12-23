pragma Singleton

import QtQuick
import Quickshell
import "lib/plugins.js" as PluginsLogic

// Config window state: which card the config window edits. The window
// itself arrives in a later task; the gear buttons call open() already.
// kind is "widget" for any card id from the Widgets page and "plugin"
// from the Plugins page; the window treats both the same for a plugin id.
Singleton {
  id: root

  property bool open: false
  property string kind: ""
  property string id: ""

  function show(targetKind: string, targetId: string): void {
    if (PluginsLogic.isPluginId(targetId) && !PluginHost.isConfigurable(targetId)) {
      return;
    }
    root.kind = targetKind;
    root.id = targetId;
    root.open = true;
  }

  function close(): void {
    root.open = false;
    root.kind = "";
    root.id = "";
  }
}
