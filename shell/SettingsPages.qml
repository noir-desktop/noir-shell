pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/settings.js" as SettingsLogic

// Registry of Settings pages. Built-in pages register once from shell.qml;
// the host reads pages in registration order inside each placement group.
// The window and the panel share one open state; the presentation key
// (or the IPC forced presentation) picks which one shows.
Singleton {
  id: root

  property var pages: []
  property string requestedId: ""
  property string activeId: ""
  property bool windowOpen: false
  // The Settings navigation is a narrow icon rail instead of the full list;
  // the window and the panel share it.
  property bool navCollapsed: false
  property bool keybindRecording: false
  property var targetScreen: null
  property var returnFocusItem: null
  property string forcedPresentation: ""
  // Presentation picked when the current open began. The key can change
  // while open (the Home picker); the showing side stays until close.
  property string openPresentation: ""

  signal openRequested
  signal closeRequested
  signal panelOpenRequested(string pageId)

  function sanitizedId(id: string): string {
    const text = typeof id === "string" ? id : String(id);
    return text.replace(/[\0-\x1f\x7f]/g, "?").slice(0, 32);
  }

  function register(id: string, label: string, icon: string, component: var, placement: string, group: string, keywords: var): bool {
    const result = SettingsLogic.addPage(root.pages, {
      id: id,
      label: label,
      icon: icon,
      component: component,
      placement: placement,
      group: group,
      keywords: keywords
    });
    if (result.ok) {
      root.pages = result.pages;
      console.log("noir-shell: settings page registered " + sanitizedId(id));
      return true;
    }
    console.warn("noir-shell: settings page rejected " + sanitizedId(id) + " (" + result.error + ")");
    return false;
  }

  function currentPresentation(): string {
    if (root.forcedPresentation === "panel" || root.forcedPresentation === "window") {
      return root.forcedPresentation;
    }
    const keyed = Config.settingsPresentation;
    return keyed === "window" ? "window" : "panel";
  }

  function select(id: string): bool {
    const target = SettingsLogic.configTarget(id);
    if (target !== null) {
      ConfigState.show(target.kind, target.id);
      return true;
    }
    for (let i = 0; i < root.pages.length; i++) {
      if (root.pages[i] && root.pages[i].id === id) {
        root.requestedId = id;
        return true;
      }
    }
    return false;
  }

  function open(pageId: string, presentation: string): void {
    root.forcedPresentation = presentation === "panel" || presentation === "window" ? presentation : "";
    const id = typeof pageId === "string" ? pageId : "";
    // Plugin and widget pseudo pages open the config window instead.
    if (SettingsLogic.configTarget(id) !== null) {
      root.select(id);
      return;
    }
    if (id === "") {
      root.requestedId = "home";
    } else if (!root.select(id)) {
      console.warn("noir-shell: settings page unknown " + sanitizedId(id));
      root.requestedId = "home";
    }
    root.openPresentation = root.currentPresentation();
    root.windowOpen = true;
    root.openRequested();
  }

  function close(): void {
    if (!root.windowOpen) {
      return;
    }
    root.windowOpen = false;
    root.forcedPresentation = "";
    root.openPresentation = "";
    root.targetScreen = null;
    root.closeRequested();
    const target = root.returnFocusItem;
    root.returnFocusItem = null;
    if (target && typeof target.forceActiveFocus === "function") {
      try {
        if (target.visible) {
          target.forceActiveFocus(Qt.OtherFocusReason);
        }
      } catch (error) {
        console.log("noir-shell: settings return focus skipped");
      }
    }
  }

  function toggle(): void {
    if (root.windowOpen) {
      root.close();
    } else {
      root.open("", "");
    }
  }

  function switchPresentation(presentation: string): void {
    const page = root.activeId !== "" ? root.activeId : "home";
    if (presentation === "window") {
      if (root.openPresentation === "window" && root.windowOpen) {
        return;
      }
      root.open(page, "window");
    } else {
      if (root.openPresentation === "panel" && root.windowOpen) {
        return;
      }
      root.close();
      Qt.callLater(() => root.panelOpenRequested(page));
    }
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

  IpcHandler {
    target: "settings"

    function open(page: string): void {
      root.open(page || "", "");
    }

    function openWindow(page: string): void {
      root.open(page || "", "window");
    }

    function openPanel(page: string): void {
      root.open(page || "", "panel");
    }

    function close(): void {
      root.close();
    }

    function toggle(): void {
      root.toggle();
    }
  }
}
