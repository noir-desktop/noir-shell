import QtQuick
import QtTest
import "../shell/lib/profile.js" as ProfileLogic

TestCase {
  name: "ProfileHelpers"

  function test_uptime_long() {
    compare(ProfileLogic.formatUptimeLong(62580), "up 17 hours, 23 minutes");
    compare(ProfileLogic.formatUptimeLong(3660), "up 1 hour, 1 minute");
    compare(ProfileLogic.formatUptimeLong(183600), "up 2 days, 3 hours");
    compare(ProfileLogic.formatUptimeLong(172800), "up 2 days");
    compare(ProfileLogic.formatUptimeLong(86400), "up 1 day");
    compare(ProfileLogic.formatUptimeLong(7200), "up 2 hours");
    compare(ProfileLogic.formatUptimeLong(30), "up less than a minute");
  }

  function test_uptime_invalid() {
    compare(ProfileLogic.formatUptimeLong(-1), null);
    compare(ProfileLogic.formatUptimeLong(NaN), null);
    compare(ProfileLogic.formatUptimeLong("x"), null);
    compare(ProfileLogic.formatUptimeLong(undefined), null);
  }

  function test_compositor() {
    compare(ProfileLogic.compositorName("Umbriel:niri"), "Umbriel");
    compare(ProfileLogic.compositorName(""), "Wayland");
    compare(ProfileLogic.compositorName(":niri"), "Wayland");
    compare(ProfileLogic.compositorName(null), "Wayland");
    compare(ProfileLogic.compositorName(undefined), "Wayland");
  }

  function test_initial() {
    compare(ProfileLogic.initial("fernando"), "F");
    compare(ProfileLogic.initial(""), "?");
  }

  function test_split_time_24h() {
    compare(ProfileLogic.splitTime(new Date(2026, 11, 12, 15, 42), Qt.locale("pt_BR")), { hour: "15", minute: "42", suffix: "" });
    compare(ProfileLogic.splitTime(new Date(2026, 11, 12, 9, 5), Qt.locale("pt_BR")), { hour: "09", minute: "05", suffix: "" });
  }

  function test_split_time_12h() {
    compare(ProfileLogic.splitTime(new Date(2026, 11, 12, 15, 42), Qt.locale("en_US")), { hour: "3", minute: "42", suffix: "PM" });
  }
}
