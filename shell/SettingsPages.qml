pragma Singleton

import QtQuick
import Quickshell
import "lib/settings.js" as SettingsLogic

// Registry of Settings pages. Built-in pages register once from shell.qml;
// the host reads pages in registration order inside each placement group.
Singleton {
  id: root

  property var pages: []
  property string requestedId: ""
  property string activeId: ""

  function sanitizedId(id: string): string {
    const text = typeof id === "string" ? id : String(id);
    return text.replace(/[\0-\x1f\x7f]/g, "?").slice(0, 32);
  }

  function register(id: string, label: string, icon: string, component: var, placement: string): bool {
    const result = SettingsLogic.addPage(root.pages, {
      id: id,
      label: label,
      icon: icon,
      component: component,
      placement: placement
    });
    if (result.ok) {
      root.pages = result.pages;
      console.log("noir-shell: settings page registered " + sanitizedId(id));
      return true;
    }
    console.warn("noir-shell: settings page rejected " + sanitizedId(id) + " (" + result.error + ")");
    return false;
  }

  function select(id: string): bool {
    for (let i = 0; i < root.pages.length; i++) {
      if (root.pages[i] && root.pages[i].id === id) {
        root.requestedId = id;
        return true;
      }

      function unregister(id: string): bool {
        const result = SettingsLogic.removePage(root.pages, id);
        if (result.ok) {
          root.pages = result.pages;
          if (root.activeId === id) {
            root.activeId = "";
          }
          console.log("noir-shell: settings page unregistered " + sanitizedId(id));
        }
        return result.ok;
      }
    }
    return false;
  }
}
