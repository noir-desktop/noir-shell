import QtQuick
import QtTest
import "../shell/lib/updates.js" as Updates

TestCase {
  name: "UpdatesLogic"

  function test_parse_update_lines() {
    const text = "breeze-icons 6.32.0-1.1 -> 6.33.0-1.1\njunk line here\nlinux 6.18.1.arch1-1 -> 6.18.2.arch1-1\n";
    const rows = Updates.parseUpdateLines(text);
    compare(rows.length, 2);
    compare(rows[0], { name: "breeze-icons", old: "6.32.0-1.1", new: "6.33.0-1.1" });
    compare(rows[1].name, "linux");
    compare(Updates.parseUpdateLines(""), []);
    compare(Updates.parseUpdateLines("nothing matches\n"), []);
  }

  function test_parse_update_lines_vcs_latest() {
    const rows = Updates.parseUpdateLines("luciole-git 1.1.0.r735.g7c45f3997-1 -> latest-commit\n");
    compare(rows.length, 1);
    compare(rows[0].new, "latest-commit");
  }

  function test_classify_checkupdates() {
    compare(Updates.classifyCheckupdates(0, ""), { status: "ok", empty: false });
    compare(Updates.classifyCheckupdates(2, ""), { status: "ok", empty: true });
    compare(Updates.classifyCheckupdates(1, "Cannot fetch updates"), { status: "offline", empty: false });
    compare(Updates.classifyCheckupdates(1, "other error").status, "error");
    compare(Updates.classifyCheckupdates(3, "").status, "error");
  }

  function test_classify_aur() {
    compare(Updates.classifyAur(0, "a 1 -> 2\n"), { status: "ok", empty: false });
    compare(Updates.classifyAur(1, ""), { status: "ok", empty: true });
    compare(Updates.classifyAur(127, ""), { status: "missing", empty: false });
    compare(Updates.classifyAur(1, "a 1 -> 2\n").status, "error");
  }

  function test_parse_flatpak() {
    const rows = Updates.parseFlatpak("org.example.App\t1.2.3\norg.example.Other\n");
    compare(rows.length, 2);
    compare(rows[0], { name: "org.example.App", version: "1.2.3" });
    compare(rows[1], { name: "org.example.Other", version: "" });
    compare(Updates.parseFlatpak(""), []);
  }

  function test_parse_sizes_and_format() {
    compare(Updates.parseSizes("1000\n2000\njunk\n"), 3000);
    compare(Updates.parseSizes("no integers\n"), null);
    compare(Updates.parseSizes(""), null);
    compare(Updates.formatSize(985639418), "940.0 MiB");
    compare(Updates.formatSize(512), "0.5 KiB");
    compare(Updates.formatSize(2147483648), "2.0 GiB");
  }

  function test_parse_rfc822() {
    compare(Updates.parseRfc822("Tue, 08 Dec 2026 15:42:33 +0000"), Date.UTC(2026, 11, 8, 15, 42, 33));
    compare(Updates.parseRfc822("Tue, 08 Dec 2026 17:42:33 +0200"), Date.UTC(2026, 11, 8, 15, 42, 33));
    verify(isNaN(Updates.parseRfc822("not a date")));
  }

  function test_parse_news() {
    const xml = '<?xml version="1.0"?><rss version="2.0"><channel>'
      + '<item><title>Delays in onboarding</title><link>https://archlinux.org/news/delays-in-onboarding/</link>'
      + '<pubDate>Tue, 08 Dec 2026 15:42:33 +0000</pubDate><description>x</description></item>'
      + '<item><title>Fish &amp; chips</title><link>https://archlinux.org/news/fish-chips/</link>'
      + '<pubDate>Mon, 07 Dec 2026 10:00:00 +0000</pubDate><description>x</description></item>'
      + '<item><title>Outside</title><link>https://example.com/news/x/</link>'
      + '<pubDate>Sun, 06 Dec 2026 10:00:00 +0000</pubDate><description>x</description></item>'
      + '</channel></rss>';
    const items = Updates.parseNews(xml);
    compare(items.length, 2);
    compare(items[0].title, "Delays in onboarding");
    compare(items[1].title, "Fish & chips");
    verify(items[0].pubMs > items[1].pubMs);
    compare(Updates.parseNews("too short"), []);
  }

  function test_news_seen_helpers() {
    const items = [
      { title: "New", link: "https://archlinux.org/news/a/", pubMs: 3000 },
      { title: "Old", link: "https://archlinux.org/news/b/", pubMs: 1000 }
    ];
    compare(Updates.unreadNews(items, 2000).title, "New");
    compare(Updates.unreadNews(items, 3000), null);
    compare(Updates.unreadNews([], 0), null);
    compare(Updates.initialSeen(items), 3000);
    compare(Updates.initialSeen([]), 0);
  }

  function test_push_history_caps() {
    let history = [];
    for (let i = 0; i < 16; i++) {
      history = Updates.pushHistory(history, { ms: i, pending: i }, 15);
    }
    compare(history.length, 15);
    compare(history[0].ms, 1);
    compare(history[14].ms, 15);
  }

  function test_set_hash_order_independent() {
    const a = [{ source: "pacman", name: "x", new: "2" }, { source: "aur", name: "y", new: "3" }];
    const b = [{ source: "aur", name: "y", new: "3" }, { source: "pacman", name: "x", new: "2" }];
    compare(Updates.setHash(a), Updates.setHash(b));
    compare(Updates.setHash([]), "811c9dc5");
    const c = [{ source: "pacman", name: "x", new: "4" }];
    verify(Updates.setHash(a) !== Updates.setHash(c));
  }

  function test_is_dismissed() {
    compare(Updates.isDismissed({ dismissedHash: "a1b2c3d4", currentHash: "a1b2c3d4" }), true);
    compare(Updates.isDismissed({ dismissedHash: "a1b2c3d4", currentHash: "ffff0000" }), false);
    compare(Updates.isDismissed({ dismissedHash: "", currentHash: "" }), false);
  }

  function test_valid_update_command() {
    compare(Updates.validUpdateCommand(["xdg-terminal-exec", "paru", "-Syu"]), true);
    compare(Updates.validUpdateCommand([]), false);
    compare(Updates.validUpdateCommand(["/usr/bin/x"]), false);
    compare(Updates.validUpdateCommand(["a", 1]), false);
    compare(Updates.validUpdateCommand("foo"), false);
    compare(Updates.validUpdateCommand(null), false);
  }

  function test_valid_aur_helper() {
    compare(Updates.validAurHelper("paru"), true);
    compare(Updates.validAurHelper("yay"), true);
    compare(Updates.validAurHelper("apt"), false);
    compare(Updates.validAurHelper("./x"), false);
  }

  function test_first_terminal_preference_order() {
    compare(Updates.firstTerminal("/usr/bin/kitty\n/usr/bin/ghostty\n"), "ghostty");
    compare(Updates.firstTerminal("/usr/bin/xterm\n"), "xterm");
    compare(Updates.firstTerminal(""), null);
  }

  function test_resolve_update_command() {
    compare(Updates.resolveUpdateCommand(["foot", "-e", "topgrade"], { terminal: null }, ""), ["foot", "-e", "topgrade"]);
    compare(Updates.resolveUpdateCommand(null, { terminal: "ghostty" }, "paru"), ["ghostty", "-e", "paru", "-Syu"]);
    compare(Updates.resolveUpdateCommand(null, { terminal: "kitty" }, "yay"), ["kitty", "yay", "-Syu"]);
    compare(Updates.resolveUpdateCommand(null, { terminal: null }, "paru"), []);
    compare(Updates.resolveUpdateCommand(null, { terminal: "kitty" }, ""), []);
    compare(Updates.resolveUpdateCommand(["a", 1], { terminal: "kitty" }, "yay"), ["kitty", "yay", "-Syu"]);
  }

  function test_resolve_update_command_with_flatpak() {
    const ghostty = { terminal: "ghostty" };
    compare(Updates.resolveUpdateCommand(null, ghostty, "paru", true),
      ["ghostty", "-e", "sh", "-c", '"$1" -Syu && exec flatpak update', "noir-updates", "paru"]);
    compare(Updates.resolveUpdateCommand(null, ghostty, "paru", false),
      ["ghostty", "-e", "paru", "-Syu"]);
    compare(Updates.resolveUpdateCommand(null, { terminal: "xdg-terminal-exec" }, "", true),
      ["xdg-terminal-exec", "flatpak", "update"]);
    compare(Updates.resolveUpdateCommand(null, { terminal: null }, "paru", true), []);
    compare(Updates.resolveUpdateCommand(["foot", "topgrade"], ghostty, "paru", true),
      ["foot", "topgrade"]);
  }

  function test_panel_spinner_policy() {
    // The checking glyph spins only while the panel is open, its card is
    // visible, a check runs and panel motion is enabled.
    verify(Updates.spinnerRunning(true, true, true, 1));
    verify(!Updates.spinnerRunning(false, true, true, 1));
    verify(!Updates.spinnerRunning(true, false, true, 1));
    verify(!Updates.spinnerRunning(true, true, false, 1));
    verify(!Updates.spinnerRunning(true, true, true, 0));
    verify(!Updates.spinnerRunning(true, true, true, -1));
    verify(!Updates.spinnerRunning(false, false, false, 0));
  }

  function test_bar_label() {
    compare(Updates.barLabel({ pending: 52, status: "ok", unread: false, showZero: false }),
      { text: "52", visible: true, dot: false, icon: "package" });
    compare(Updates.barLabel({ pending: 52, status: "checking", unread: true, showZero: false }),
      { text: "52", visible: true, dot: true, icon: "loader-circle" });
    compare(Updates.barLabel({ pending: 0, status: "ok", unread: false, showZero: false }),
      { text: "0", visible: false, dot: false, icon: "package" });
    compare(Updates.barLabel({ pending: 0, status: "ok", unread: false, showZero: true }),
      { text: "0", visible: true, dot: false, icon: "package" });
    compare(Updates.barLabel({ pending: 3, status: "ok", unread: true, showZero: true }).dot, true);
  }

  function test_headline_age_clock() {
    compare(Updates.headline(1), "1 package to upgrade");
    compare(Updates.headline(0), "0 packages to upgrade");
    compare(Updates.headline(52), "52 packages to upgrade");
    compare(Updates.ageText(2520000, 0), "42m ago");
    compare(Updates.ageText(10800000, 0), "3h ago");
    compare(Updates.ageText(172800000, 0), "2d ago");
    compare(Updates.ageText(10000, 0), "just now");
    compare(Updates.ageText(0, 10000), "just now");
    const local = new Date(2026, 11, 8, 14, 8);
    compare(Updates.clockText(local.getTime()), "14:08");
  }

  function test_encode_decode_round_trip() {
    const state = {
      checkedMs: 1000,
      packages: [{ source: "pacman", name: "a", old: "1", new: "2" }],
      sizeBytes: 3000,
      history: [{ ms: 1, pending: 2 }],
      dismissedHash: "abcd1234",
      newsSeenMs: 500
    };
    const back = Updates.decode(Updates.encode(state), 2000);
    compare(back.checkedMs, 1000);
    compare(back.packages.length, 1);
    compare(back.sizeBytes, 3000);
    compare(back.history, [{ ms: 1, pending: 2 }]);
    compare(back.dismissedHash, "abcd1234");
    compare(back.newsSeenMs, 500);
  }

  function test_decode_rejects_bad_state() {
    compare(Updates.decode("not json", 2000), null);
    compare(Updates.decode(Updates.encode({ checkedMs: 5000, packages: [], sizeBytes: null, history: [], dismissedHash: "", newsSeenMs: 0 }), 2000), null);
    compare(Updates.decode('{"version":2}', 2000), null);
    const dirty = Updates.decode(Updates.encode({
      checkedMs: 1000, packages: [], sizeBytes: null,
      history: [{ ms: 1, pending: 2 }, { ms: "x", pending: 1 }, null],
      dismissedHash: "", newsSeenMs: 0
    }), 2000);
    compare(dirty.history, [{ ms: 1, pending: 2 }]);
  }
}
