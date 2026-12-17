import QtQuick
import QtTest
import "../shell/lib/tooltip.js" as Tooltip

TestCase {
  name: "TooltipLogic"

  function test_clean_truncates_and_strips_controls() {
    compare(Tooltip.clean("a\x00b\nc", 10), "abc");
    compare(Tooltip.clean("abcdefghij", 6), "abcde…");
    compare(Tooltip.clean(null, 10), "");
  }

  function test_updates_rows() {
    const idle = Tooltip.updatesRows({ status: "idle", pending: 0, pacman: 0, aur: 0, flatpak: 0, checkedText: "", newsUnread: false });
    compare(idle.rows[0], { label: "Status", value: "Not checked yet" });

    const pending = Tooltip.updatesRows({ status: "ok", pending: 5, pacman: 3, aur: 2, flatpak: 0, checkedText: "14:08", newsUnread: true });
    compare(pending.rows[0], { label: "Pending", value: "5 packages" });
    compare(pending.rows[1], { label: "Pacman", value: "3" });
    compare(pending.rows[2], { label: "AUR", value: "2" });
    compare(pending.rows[3], { label: "Arch news", value: "1 unread" });
    compare(pending.rows[4], { label: "Checked", value: "14:08" });

    const one = Tooltip.updatesRows({ status: "ok", pending: 1, pacman: 1, aur: 0, flatpak: 0, checkedText: "", newsUnread: false });
    compare(one.rows[0].value, "1 package");
  }

  function test_metrics_rows() {
    const m = Tooltip.metricsRows({
      cpuPercent: 18,
      tempText: "64°C",
      memText: "13.1 GiB (42%)",
      diskText: "268.5 GiB free",
      downText: "1.2 MB/s",
      upText: "42 KB/s"
    });
    compare(m.rows.length, 6);
    compare(m.rows[0], { label: "CPU", value: "18%" });
    compare(m.rows[1], { label: "Temp", value: "64°C" });
    compare(m.rows[2], { label: "RAM", value: "13.1 GiB (42%)" });
    compare(m.rows[3], { label: "Disk", value: "268.5 GiB free" });
    compare(m.rows[4], { label: "Download", value: "1.2 MB/s" });
    compare(m.rows[5], { label: "Upload", value: "42 KB/s" });

    const empty = Tooltip.metricsRows({});
    compare(empty.rows[0], { label: "Metrics", value: "Collecting..." });
  }

  function test_wifi_and_audio_rows() {
    const wifi = Tooltip.wifiRows({ state: "connected", ssid: "~LUKE, EU SOU SEU WI-FI!", strength: 98, count: 7 });
    compare(wifi.rows[0], { label: "Network", value: "~LUKE, EU SOU SEU WI-FI!" });
    compare(wifi.rows[1], { label: "Signal", value: "98%" });
    compare(wifi.rows[2], { label: "Networks", value: "7 available" });

    const audio = Tooltip.audioRows({ volumePercent: 60, muted: false, sinkName: "Oraimo BoomPop Pro", micPercent: 80, micMuted: true });
    compare(audio.rows[0], { label: "Volume", value: "60%" });
    compare(audio.rows[1], { label: "Device", value: "Oraimo BoomPop Pro" });
    compare(audio.rows[2], { label: "Mic", value: "Muted" });
  }

  function test_clock_weather_text() {
    compare(Tooltip.weatherText(true, { temperature: 24, code: 0 }, "metric"), "24°C Clear");
    compare(Tooltip.weatherText(true, { temperature: 75, code: 1 }, "imperial"), "75°F Mostly clear");
    compare(Tooltip.weatherText(false, null, "metric"), "");
    compare(Tooltip.weatherText(false, { temperature: 24, code: 0 }, "metric"), "");
    compare(Tooltip.weatherText(true, null, "metric"), "");
    compare(Tooltip.weatherText(true, { temperature: "x", code: 0 }, "metric"), "");
    compare(Tooltip.clockRows({}).rows[0].value, "Open calendar");
  }

  function test_ai_media_brightness_bt_notif_clock_session() {
    const ai = Tooltip.aiRows({ provider: "Claude", plan: "Max", sessionText: "6% · resets in 2h", weeklyText: "45% · resets in 4d" });
    compare(ai.rows[0], { label: "Claude", value: "Max" });
    compare(ai.rows[1], { label: "Session", value: "6% · resets in 2h" });

    const media = Tooltip.mediaRows({ available: true, title: "Song", artist: "Artist", state: "playing" });
    compare(media.rows[0], { label: "Title", value: "Song" });
    compare(media.rows[1], { label: "Artist", value: "Artist" });

    const bright = Tooltip.brightnessRows({ percent: "75%", nightLight: true });
    compare(bright.rows[0], { label: "Brightness", value: "75%" });
    compare(bright.rows[1], { label: "Night light", value: "On" });

    const bt = Tooltip.bluetoothRows({ state: "connected", connectedNames: ["Headphones"] });
    compare(bt.rows[0], { label: "Bluetooth", value: "Connected" });
    compare(bt.rows[1], { label: "Devices", value: "Headphones" });

    const notif = Tooltip.notificationRows({ unseen: 3, dnd: false });
    compare(notif.rows[0], { label: "Unread", value: "3" });
    compare(notif.rows[1], { label: "Do Not Disturb", value: "Off" });

    const battery = Tooltip.batteryRows({ state: "discharging", percent: 87, remaining: "4 h 12 min remaining" });
    compare(battery.rows[0], { label: "Battery", value: "87% · Discharging" });
    compare(battery.rows[1], { label: "Remaining", value: "4 h 12 min remaining" });
    const batteryOff = Tooltip.batteryRows({ state: "unavailable" });
    compare(batteryOff.rows[0], { label: "Battery", value: "Unavailable" });

    const clock = Tooltip.clockRows({ dateText: "Mon, Dec 14", timeText: "8:30 PM", weatherText: "24°C Clear" });
    compare(clock.rows.length, 3);
    compare(Tooltip.launcherRows().rows[0].label, "Launcher");
    compare(Tooltip.sessionRows().rows[0].label, "Session");

    compare(Tooltip.pluginsRows({ enabled: 0, names: [] }).rows[0], { label: "Plugins", value: "No plugins on" });
    compare(Tooltip.pluginsRows({ enabled: 1, names: ["Hello World"] }).rows[0], { label: "Plugin", value: "Hello World" });
    compare(Tooltip.pluginsRows({ enabled: 3, names: ["A", "B", "C"] }).rows[0], { label: "Plugins", value: "3 on" });
  }
}
