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

  function loadName(): string {
    return ProfileLogic.systemDisplayName(passwdSource.text(), root.login);
  }

  FileView {
    id: passwdSource

    path: "/etc/passwd"
    blockAllReads: true
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
  }
}
