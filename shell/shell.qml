import Quickshell

// Noir Shell entry point: one Quickshell process, one bar per screen.
ShellRoot {
  Variants {
    model: Quickshell.screens

    Bar {}
  }
}
