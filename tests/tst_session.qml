import QtQuick
import QtTest
import "../shell/lib/session.js" as SessionLogic

TestCase {
  name: "SessionCommands"

  function test_actions_in_order() {
    const actions = SessionLogic.ACTIONS;
    compare(actions.map(a => a.id), ["lock", "sleep", "restart", "shutdown", "logout"]);
    compare(actions.map(a => a.label), ["Lock", "Sleep", "Restart", "Shutdown", "Logout"]);
    compare(actions.map(a => a.icon), ["lock", "moon", "rotate-cw", "power", "log-out"]);
    for (const action of actions) {
      compare(action.destructive, action.id === "shutdown");
    }
  }

  function test_defaults_when_absent() {
    for (const raw of [undefined, {}, { commands: {} }]) {
      const result = SessionLogic.parseSessionCommands(raw);
      compare(result.value.lock, ["noir-lock"]);
      compare(result.value.sleep, ["systemctl", "suspend"]);
      compare(result.value.restart, ["systemctl", "reboot"]);
      compare(result.value.shutdown, ["systemctl", "poweroff"]);
      compare(result.value.logout, ["umbriel", "msg", "session-quit", "skip-confirmation"]);
      verify(result.valid);
    }
  }

  function test_custom_lock_keeps_defaults() {
    const result = SessionLogic.parseSessionCommands({ commands: { lock: ["loginctl", "lock-session"] } });
    compare(result.value.lock, ["loginctl", "lock-session"]);
    compare(result.value.sleep, ["systemctl", "suspend"]);
    compare(result.value.restart, ["systemctl", "reboot"]);
    compare(result.value.shutdown, ["systemctl", "poweroff"]);
    compare(result.value.logout, ["umbriel", "msg", "session-quit", "skip-confirmation"]);
    verify(result.valid);
  }

  function test_invalid_entries_fall_back() {
    for (const bad of ["x", [], ["ok", 3], ["ok", ""], [""]]) {
      const result = SessionLogic.parseSessionCommands({ commands: { lock: bad } });
      compare(result.value.lock, ["noir-lock"]);
      compare(result.value.sleep, ["systemctl", "suspend"]);
      verify(!result.valid);
    }
  }

  function test_unknown_action_marks_invalid() {
    const result = SessionLogic.parseSessionCommands({ commands: { hibernate: ["systemctl", "hibernate"] } });
    compare(result.value.lock, ["noir-lock"]);
    verify(!result.valid);
  }

  function test_non_object_session_marks_invalid() {
    for (const raw of ["x", [], ["lock"], 3]) {
      const result = SessionLogic.parseSessionCommands(raw);
      compare(result.value.lock, ["noir-lock"]);
      verify(!result.valid);
    }
    const badCommands = SessionLogic.parseSessionCommands({ commands: "x" });
    compare(badCommands.value.lock, ["noir-lock"]);
    verify(!badCommands.valid);
  }

  function test_default_logout_routes_to_quit_request() {
    verify(SessionLogic.isDefaultLogout(["umbriel", "msg", "session-quit", "skip-confirmation"]));
    verify(!SessionLogic.isDefaultLogout(["umbriel", "msg", "session-quit"]));
    verify(!SessionLogic.isDefaultLogout(null));
    verify(!SessionLogic.isDefaultLogout("umbriel msg session-quit"));
  }

  function test_move_selection() {
    compare(SessionLogic.moveSelection(0, 1, 0), 0);
    compare(SessionLogic.moveSelection(0, 1, 5), 1);
    compare(SessionLogic.moveSelection(4, 1, 5), 0);
    compare(SessionLogic.moveSelection(0, -1, 5), 4);
    compare(SessionLogic.moveSelection(2, 0, 5), 2);
  }
}
