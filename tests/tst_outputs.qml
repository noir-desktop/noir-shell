import QtQuick
import QtTest
import "../shell/lib/outputs.js" as Outputs

TestCase {
  name: "ShellOutputs"

  function test_record_failure_creates_or_preserves_records() {
    const records = {};
    const next = Outputs.recordFailure(records, "DP-1", 1000);
    compare(next, {"DP-1": {attempts: 0, since: 1000}});
    compare(records, {});

    const known = Outputs.recordFailure(next, "DP-1", 2000);
    compare(known, next);
  }

  function test_clear_failure_returns_copy_without_name() {
    const records = {"DP-1": {attempts: 2, since: 1000}};
    const next = Outputs.clearFailure(records, "DP-1");
    compare(next, {});
    compare(records, {"DP-1": {attempts: 2, since: 1000}});
    compare(Outputs.clearFailure(records, "HDMI-A-1"), records);
  }

  function test_record_retry_updates_attempts_only() {
    const records = {"DP-1": {attempts: 1, since: 1000}};
    compare(Outputs.recordRetry(records, "DP-1", "timer"),
      {"DP-1": {attempts: 2, since: 1000}});
    compare(Outputs.recordRetry(records, "DP-1", "change"),
      {"DP-1": {attempts: 0, since: 1000}});
    compare(Outputs.recordRetry(records, "HDMI-A-1", "timer"), records);
  }

  function test_retry_due_uses_record_and_kind() {
    verify(!Outputs.retryDue(undefined, "timer"));
    verify(!Outputs.retryDue({attempts: 3, since: 1000}, "timer"));
    verify(Outputs.retryDue({attempts: 2, since: 1000}, "timer"));
    verify(Outputs.retryDue({attempts: 3, since: 1000}, "change"));
  }

  function test_without_names_keeps_input_order() {
    const screens = [{name: "eDP-1"}, {name: "DP-1"}, {name: "DP-10"}];
    compare(Outputs.withoutNames(screens, ["DP-1"]), [screens[0], screens[2]]);
  }

  function test_prune_records_drops_disappeared_outputs() {
    const records = {
      "DP-1": {attempts: 1, since: 1000},
      "DP-10": {attempts: 2, since: 1000}
    };
    compare(Outputs.pruneRecords(records, ["DP-1"]), {
      "DP-1": {attempts: 1, since: 1000}
    });
  }

  function test_output_name_validation() {
    verify(Outputs.isValidOutputName("DP-1"));
    verify(!Outputs.isValidOutputName(""));
    verify(!Outputs.isValidOutputName("DP 1\nbad"));
    verify(!Outputs.isValidOutputName("x".repeat(65)));
  }
}
