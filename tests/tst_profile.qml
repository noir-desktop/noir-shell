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

  function test_display_name() {
    compare(ProfileLogic.displayName("Ada", "fernando"), "Ada");
    compare(ProfileLogic.displayName("", "fernando"), "fernando");
    compare(ProfileLogic.displayName("", ""), "user");
    compare(ProfileLogic.displayName(undefined, undefined), "user");
  }

  function test_avatar_path() {
    compare(ProfileLogic.avatarPath("~/Pictures/avatar.png", "/var/tmp/u"), "/var/tmp/u/Pictures/avatar.png");
    compare(ProfileLogic.avatarPath("", "/var/tmp/u"), "/var/tmp/u/.face.icon");
    compare(ProfileLogic.avatarPath("", ""), "");
    compare(ProfileLogic.avatarPath("", undefined), "");
  }

  function test_system_display_name() {
    const passwd = "root:x:0:0:root:/root:/bin/bash\n"
      + "nandomoreira:x:1000:1000:Fernando Moreira,,,:/home/nandomoreira:/bin/bash\n"
      + "nobody:x:65534:65534:nobody:/nonexistent:/usr/sbin/nologin\n";
    compare(ProfileLogic.systemDisplayName(passwd, "nandomoreira"), "Fernando Moreira");
    compare(ProfileLogic.systemDisplayName(passwd, "nobody"), "nobody");
    compare(ProfileLogic.systemDisplayName(passwd, "unknown"), "unknown");
    compare(ProfileLogic.systemDisplayName("not a passwd file", "nandomoreira"), "nandomoreira");
    compare(ProfileLogic.systemDisplayName("", "nandomoreira"), "nandomoreira");
    compare(ProfileLogic.systemDisplayName(undefined, "nandomoreira"), "nandomoreira");
    compare(ProfileLogic.systemDisplayName(passwd, ""), "user");
    compare(ProfileLogic.systemDisplayName(passwd, undefined), "user");
  }

  function test_is_avatar_image() {
    verify(ProfileLogic.isAvatarImage("avatar.png"));
    verify(ProfileLogic.isAvatarImage("photo.JPG"));
    verify(ProfileLogic.isAvatarImage("pic.jpeg"));
    verify(ProfileLogic.isAvatarImage("pic.WEBP"));
    verify(!ProfileLogic.isAvatarImage("avatar.svg"));
    verify(!ProfileLogic.isAvatarImage("avatar.txt"));
    verify(!ProfileLogic.isAvatarImage(""));
    verify(!ProfileLogic.isAvatarImage(".png"));
  }

  function test_accounts_user_path() {
    compare(ProfileLogic.accountsUserPath('o "/org/freedesktop/Accounts/User1000"\n'), "/org/freedesktop/Accounts/User1000");
    compare(ProfileLogic.accountsUserPath(""), "");
    compare(ProfileLogic.accountsUserPath('o "/evil/path"'), "");
  }

  function test_accounts_set_args() {
    compare(
      ProfileLogic.accountsSetArgs("/org/freedesktop/Accounts/User1000", "SetRealName", "Ada"),
      ["busctl", "call", "org.freedesktop.Accounts", "/org/freedesktop/Accounts/User1000", "org.freedesktop.Accounts.User", "SetRealName", "s", "Ada"]
    );
    compare(ProfileLogic.accountsSetArgs("", "SetRealName", "Ada"), []);
  }
}
