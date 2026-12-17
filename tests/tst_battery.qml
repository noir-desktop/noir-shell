import QtQuick
import QtTest
import "../shell/lib/battery.js" as BatteryLogic

// Unit tests for pure battery helpers (no compositor needed).
TestCase {
  name: "BatteryLogic"

  function test_battery_state_basic() {
    compare(BatteryLogic.batteryState(true, "Discharging", 87, 15), "discharging");
    compare(BatteryLogic.batteryState(true, "Discharging", 15, 15), "low");
    compare(BatteryLogic.batteryState(true, "Discharging", 5, 15), "low");
    compare(BatteryLogic.batteryState(true, "Charging", 5, 15), "charging");
    compare(BatteryLogic.batteryState(true, "Charging", 87, 15), "charging");
    compare(BatteryLogic.batteryState(true, "FullyCharged", 100, 15), "full");
    compare(BatteryLogic.batteryState(true, "Empty", 0, 15), "low");
  }

  function test_battery_state_pending() {
    compare(BatteryLogic.batteryState(true, "PendingCharge", 50, 15), "pending");
    compare(BatteryLogic.batteryState(true, "PendingDischarge", 50, 15), "pending");
    compare(BatteryLogic.batteryState(true, "Unknown", 50, 15), "pending");
    compare(BatteryLogic.batteryState(true, "SomethingElse", 50, 15), "pending");
  }

  function test_battery_state_unavailable() {
    compare(BatteryLogic.batteryState(false, "Discharging", 87, 15), "unavailable");
    compare(BatteryLogic.batteryState(false, "Charging", 50, 15), "unavailable");
    compare(BatteryLogic.batteryState(true, "Discharging", NaN, 15), "unavailable");
    compare(BatteryLogic.batteryState(true, "Discharging", Infinity, 15), "unavailable");
    compare(BatteryLogic.batteryState(true, "Discharging", undefined, 15), "unavailable");
  }

  function test_bar_icon() {
    compare(BatteryLogic.barIcon("charging", 5), "battery-charging");
    compare(BatteryLogic.barIcon("low", 10), "battery-low");
    compare(BatteryLogic.barIcon("full", 100), "battery-full");
    compare(BatteryLogic.barIcon("unavailable", 0), "battery");
    compare(BatteryLogic.barIcon("discharging", 87), "battery-full");
    compare(BatteryLogic.barIcon("discharging", 80), "battery-full");
    compare(BatteryLogic.barIcon("discharging", 79), "battery-medium");
    compare(BatteryLogic.barIcon("discharging", 40), "battery-medium");
    compare(BatteryLogic.barIcon("discharging", 39), "battery-low");
    compare(BatteryLogic.barIcon("pending", 90), "battery-full");
    compare(BatteryLogic.barIcon("pending", 50), "battery-medium");
    compare(BatteryLogic.barIcon("pending", 10), "battery-low");
  }

  function test_format_duration() {
    compare(BatteryLogic.formatDuration(15120), "4 h 12 min");
    compare(BatteryLogic.formatDuration(2100), "35 min");
    compare(BatteryLogic.formatDuration(3600), "1 h 0 min");
    compare(BatteryLogic.formatDuration(3599.6), "59 min");
    compare(BatteryLogic.formatDuration(60), "1 min");
    compare(BatteryLogic.formatDuration(90), "1 min");
    compare(BatteryLogic.formatDuration(30), "< 1 min");
    compare(BatteryLogic.formatDuration(59.9), "< 1 min");
    compare(BatteryLogic.formatDuration(0), "");
    compare(BatteryLogic.formatDuration(-5), "");
    compare(BatteryLogic.formatDuration(NaN), "");
    compare(BatteryLogic.formatDuration(Infinity), "");
    compare(BatteryLogic.formatDuration(undefined), "");
  }

  function test_remaining_text() {
    compare(BatteryLogic.remainingText("discharging", 15120, 0), "4 h 12 min remaining");
    compare(BatteryLogic.remainingText("low", 15120, 0), "4 h 12 min remaining");
    compare(BatteryLogic.remainingText("charging", 0, 3900), "1 h 5 min until full");
    compare(BatteryLogic.remainingText("full", 0, 0), "Fully charged");
    compare(BatteryLogic.remainingText("pending", 0, 0), "Not charging");
    compare(BatteryLogic.remainingText("discharging", 0, 0), "Calculating...");
    compare(BatteryLogic.remainingText("charging", 0, 0), "Calculating...");
    compare(BatteryLogic.remainingText("unavailable", 15120, 3900), "");
  }

  function test_badge_text() {
    compare(BatteryLogic.badgeText("discharging"), "Discharging");
    compare(BatteryLogic.badgeText("charging"), "Charging");
    compare(BatteryLogic.badgeText("full"), "Fully charged");
    compare(BatteryLogic.badgeText("pending"), "Not charging");
    compare(BatteryLogic.badgeText("low"), "Low");
    compare(BatteryLogic.badgeText("unavailable"), "");
  }

  function test_health_text() {
    compare(BatteryLogic.healthText(true, 96.4), "96%");
    compare(BatteryLogic.healthText(false, 0), "n/a");
    compare(BatteryLogic.healthText(true, NaN), "n/a");
    compare(BatteryLogic.healthText(true, 0), "");
  }

  function test_cycles_text() {
    compare(BatteryLogic.cyclesText(214), "214");
    compare(BatteryLogic.cyclesText(-1), "n/a");
    compare(BatteryLogic.cyclesText(NaN), "n/a");
    compare(BatteryLogic.cyclesText(0), "");
  }

  function test_draw_text() {
    compare(BatteryLogic.drawText(8.24), "8.2 W");
    compare(BatteryLogic.drawText(-8.24), "8.2 W");
    compare(BatteryLogic.drawText(0), "0.0 W");
    compare(BatteryLogic.drawText(NaN), "n/a");
    compare(BatteryLogic.drawText(undefined), "n/a");
    compare(BatteryLogic.drawText(Infinity), "");
    compare(BatteryLogic.drawText(-Infinity), "");
  }

  function test_profiles() {
    compare(BatteryLogic.PROFILES.length, 3);
    compare(BatteryLogic.PROFILES[0].id, "saver");
    compare(BatteryLogic.PROFILES[0].label, "Saver");
    compare(BatteryLogic.PROFILES[0].icon, "leaf");
    compare(BatteryLogic.PROFILES[1].id, "balanced");
    compare(BatteryLogic.PROFILES[1].label, "Balanced");
    compare(BatteryLogic.PROFILES[1].icon, "chart-line");
    compare(BatteryLogic.PROFILES[2].id, "performance");
    compare(BatteryLogic.PROFILES[2].label, "Performance");
    compare(BatteryLogic.PROFILES[2].icon, "zap");
  }

  function test_chip_state() {
    compare(BatteryLogic.chipState("saver", "saver", true, true), "active");
    compare(BatteryLogic.chipState("balanced", "saver", true, true), "inactive");
    compare(BatteryLogic.chipState("performance", "balanced", true, true), "inactive");
    compare(BatteryLogic.chipState("performance", "performance", true, true), "active");
    compare(BatteryLogic.chipState("performance", "balanced", false, true), "disabled");
    compare(BatteryLogic.chipState("saver", "saver", false, true), "active");
    compare(BatteryLogic.chipState("saver", "saver", true, false), "disabled");
    compare(BatteryLogic.chipState("balanced", "balanced", true, false), "disabled");
    compare(BatteryLogic.chipState("performance", "performance", true, false), "disabled");
  }

  function test_degraded_text() {
    compare(BatteryLogic.degradedText("HighTemperature"), "Performance is limited by high temperature");
    compare(BatteryLogic.degradedText("LapDetected"), "Performance is limited while the device is on a lap");
    compare(BatteryLogic.degradedText("None"), "");
    compare(BatteryLogic.degradedText("Other"), "");
    compare(BatteryLogic.degradedText(undefined), "");
  }

  function test_cycle_path() {
    compare(BatteryLogic.cyclePath("BAT0"), "/sys/class/power_supply/BAT0/cycle_count");
    compare(BatteryLogic.cyclePath("hid-1"), "/sys/class/power_supply/hid-1/cycle_count");
    compare(BatteryLogic.cyclePath("/"), null);
    compare(BatteryLogic.cyclePath(".."), null);
    compare(BatteryLogic.cyclePath(""), null);
    compare(BatteryLogic.cyclePath("a b"), null);
    compare(BatteryLogic.cyclePath("."), null);
    compare(BatteryLogic.cyclePath(".x"), null);
    compare(BatteryLogic.cyclePath("a/b"), null);
    compare(BatteryLogic.cyclePath("a..b"), null);
    const long = new Array(34).join("x");
    compare(BatteryLogic.cyclePath(long), null);
  }

  function test_entered_low() {
    compare(BatteryLogic.enteredLow("discharging", "low"), true);
    compare(BatteryLogic.enteredLow("low", "low"), false);
    compare(BatteryLogic.enteredLow("low", "discharging"), false);
    compare(BatteryLogic.enteredLow("charging", "low"), true);
    compare(BatteryLogic.enteredLow("unavailable", "low"), true);
    compare(BatteryLogic.enteredLow("discharging", "charging"), false);
  }
}
