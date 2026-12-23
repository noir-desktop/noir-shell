pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/profile.js" as ProfileLogic

// System identity: the login and the account display name (the first GECOS
// field, or the login when it is empty). Same source as noir-lock, so the
// shell greets the user by the name the lock screen shows.
Singleton {
  id: root

  readonly property string login: Quickshell.env("USER") || ""
  readonly property string fullName: loadName()
  property string accountsUserPath: ""
  property string pendingMethod: ""
  property string pendingValue: ""

  function loadName(): string {
    return ProfileLogic.systemDisplayName(passwdSource.text(), root.login);
  }

  function syncAccountField(method: string, value: string): void {
    if (root.login === "") {
      return;
    }
    if (root.accountsUserPath === "") {
      root.pendingMethod = method;
      root.pendingValue = value;
      if (!accountsLookup.running) {
        accountsLookup.command = ["busctl", "call", "org.freedesktop.Accounts", "/org/freedesktop/Accounts", "org.freedesktop.Accounts", "FindUserByName", "s", root.login];
        accountsLookup.running = true;
      }
      return;
    }
    const args = ProfileLogic.accountsSetArgs(root.accountsUserPath, method, value);
    if (args.length === 0 || accountsUpdate.running) {
      return;
    }
    accountsUpdate.command = args;
    accountsUpdate.running = true;
  }

  FileView {
    id: passwdSource

    path: "/etc/passwd"
    blockAllReads: true
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
  }

  Connections {
    target: Config

    function onProfileNameChanged(): void {
      root.syncAccountField("SetRealName", ProfileLogic.displayName(Config.profileName, root.login));
    }

    function onProfileAvatarChanged(): void {
      root.syncAccountField("SetIconFile", ProfileLogic.avatarPath(Config.profileAvatar, Quickshell.env("HOME") || ""));
    }
  }

  Process {
    id: accountsLookup

    running: false
    stdout: StdioCollector {
      id: lookupOut
    }
    stderr: StdioCollector {}

    onExited: exitCode => {
      if (exitCode !== 0) {
        root.pendingMethod = "";
        return;
      }
      const path = ProfileLogic.accountsUserPath(lookupOut.text);
      if (path !== "") {
        root.accountsUserPath = path;
        if (root.pendingMethod !== "") {
          const method = root.pendingMethod;
          const value = root.pendingValue;
          root.pendingMethod = "";
          root.pendingValue = "";
          root.syncAccountField(method, value);
        }
      }
    }
  }

  Process {
    id: accountsUpdate

    running: false
    stdout: StdioCollector {}
    stderr: StdioCollector {}

    onExited: exitCode => {
      if (exitCode !== 0) {
        console.warn("noir-shell: accountsservice sync failed with exit " + exitCode);
      }
    }
  }
}
