import QtQuick
import QtTest
import "../shell/lib/metrics.js" as MetricsLogic

// Unit tests for pure metrics parsing and formatting (no compositor needed).
TestCase {
  name: "MetricsLogic"

  function test_cpu_percent() {
    compare(MetricsLogic.cpuPercent("cpu 100 0 50 800 50 0 0 0 0 0", "cpu 150 0 80 860 60 0 0 0 0 0"), 53);
    compare(MetricsLogic.cpuPercent("cpu 100 0 50 800 50 0 0 0 0 0", "cpu 100 0 50 800 50 0 0 0 0 0"), 0);
    compare(MetricsLogic.cpuPercent("", "cpu 150 0 80 860 60 0 0 0 0 0"), null);
    compare(MetricsLogic.cpuPercent(null, null), null);
    compare(MetricsLogic.cpuPercent("garbage", "cpu 1 2 3 4 5"), null);
  }

  function test_parse_memory() {
    var result = MetricsLogic.parseMemory("MemTotal:       32768000 kB\nMemFree:         1000000 kB\nMemAvailable:   26000000 kB\n");
    compare(result.used, 6768000 * 1024);
    compare(result.total, 32768000 * 1024);
    compare(result.percent, 21);
    compare(MetricsLogic.parseMemory(""), null);
    compare(MetricsLogic.parseMemory(null), null);
    compare(MetricsLogic.parseMemory("MemTotal: 100 kB\n"), null);
  }

  function test_net_rates() {
    var prev = "Inter-|   Receive                                                |  Transmit\n face |bytes    packets errs drop fifo frame compressed multicast|bytes    packets errs drop fifo colls carrier compressed\n  eth0: 1000 10 0 0 0 0 0 0 2000 20 0 0 0 0 0 0\n    lo: 5000 50 0 0 0 0 0 0 5000 50 0 0 0 0 0 0\n";
    var next = "Inter-|   Receive                                                |  Transmit\n face |bytes    packets errs drop fifo frame compressed multicast|bytes    packets errs drop fifo colls carrier compressed\n  eth0: 3048 10 0 0 0 0 0 0 2512 20 0 0 0 0 0 0\n    lo: 9000 50 0 0 0 0 0 0 9000 50 0 0 0 0 0 0\n";
    var rates = MetricsLogic.netRates(prev, next, 2);
    compare(rates.down, 1024);
    compare(rates.up, 256);
    compare(MetricsLogic.netRates(prev, next, 0), null);
    compare(MetricsLogic.netRates(prev, next, -1), null);
    compare(MetricsLogic.netRates("", next, 2), null);
    compare(MetricsLogic.netRates(null, null, 2), null);
  }

  function test_parse_disks() {
    var text = "Mounted on Type Used 1B-blocks\n/ btrfs 72304623616 285909975040\n/dev devtmpfs 0 4194304\n/run tmpfs 2613248 6663086080\n/snap/core squashfs 100 200\n/home btrfs 413845819392 706006220800\n";
    var entries = MetricsLogic.parseDisks(text);
    verify(entries !== null);
    compare(entries.length, 2);
    compare(entries[0].target, "/");
    compare(entries[0].used, 72304623616);
    compare(entries[0].total, 285909975040);
    compare(entries[1].target, "/home");
    compare(MetricsLogic.parseDisks(""), null);
    compare(MetricsLogic.parseDisks(null), null);
    compare(MetricsLogic.parseDisks("Mounted on Type Used 1B-blocks\n"), null);
  }

  function test_parse_disks_handles_spaces_from_right() {
    var entries = MetricsLogic.parseDisks("Mounted on Type Used 1B-blocks\n/my disk ext4 100 400\n");
    verify(entries !== null);
    compare(entries.length, 1);
    compare(entries[0].target, "/my disk");
    compare(entries[0].used, 100);
    compare(entries[0].total, 400);
    compare(entries[0].percent, 25);
  }

  function test_selectable_mounts_keeps_only_root_and_home() {
    var entries = [
      { target: "/", used: 1, total: 2, percent: 50 },
      { target: "/root", used: 1, total: 2, percent: 50 },
      { target: "/srv", used: 1, total: 2, percent: 50 },
      { target: "/boot", used: 1, total: 2, percent: 50 },
      { target: "/home", used: 1, total: 2, percent: 50 },
      { target: "/var/cache", used: 1, total: 2, percent: 50 }
    ];
    var usable = MetricsLogic.selectableMounts(entries);
    compare(usable.length, 2);
    compare(usable[0].target, "/");
    compare(usable[1].target, "/home");
    compare(MetricsLogic.selectableMounts(null), []);
  }

  function test_format_disk_primary() {
    var disk = { used: 100 * 1024 * 1024, total: 400 * 1024 * 1024, percent: 25 };
    compare(MetricsLogic.formatDiskPrimary(disk, "percent"), "25%");
    compare(MetricsLogic.formatDiskPrimary(disk, "used"), "100 MB");
    compare(MetricsLogic.formatDiskPrimary(disk, "free"), "300 MB");
    compare(MetricsLogic.formatDiskPrimary(disk, "other"), "25%");
    compare(MetricsLogic.formatDiskPrimary(null, "percent"), null);
  }

  function test_shared_system_widget_display_settings() {
    const disk = { used: 100, total: 400, percent: 25 };
    compare(MetricsLogic.diskBarFraction(disk, "percent"), 0.25);
    compare(MetricsLogic.diskBarFraction(disk, "used"), 0.25);
    compare(MetricsLogic.diskBarFraction(disk, "free"), 0.75);
    compare(MetricsLogic.diskBarFraction(null, "free"), 0);
    compare(MetricsLogic.diskBarFraction({ used: 5, total: 0 }, "used"), 0);
    compare(MetricsLogic.visibleMetricIds({ cpu: true, memory: false, network: true, disk: true }),
      ["cpu", "network", "disk"]);
    compare(MetricsLogic.visibleMetricIds({}), []);
  }

  function test_select_disk() {
    var entries = [{ target: "/", used: 25, total: 100, percent: 25 }, { target: "/home", used: 50, total: 100, percent: 50 }];
    compare(MetricsLogic.selectDisk(entries, "/home").target, "/home");
    compare(MetricsLogic.selectDisk(entries, "/missing"), null);
    compare(MetricsLogic.selectDisk([], "/"), null);
    compare(MetricsLogic.selectDisk(null, "/"), null);
  }

  function test_parse_process_snapshot() {
    var snap = MetricsLogic.parseProcessSnapshot("100.0\n123\t456\t789\t10\tghostty\n");
    verify(snap !== null);
    compare(snap.time, 100.0);
    compare(snap.rows.length, 1);
    compare(snap.rows[0].pid, 123);
    compare(snap.rows[0].start, 456);
    compare(snap.rows[0].cpu, 789);
    compare(snap.rows[0].rssPages, 10);
    compare(snap.rows[0].name, "ghostty");
    compare(MetricsLogic.parseProcessSnapshot(""), null);
    compare(MetricsLogic.parseProcessSnapshot(null), null);
    compare(MetricsLogic.parseProcessSnapshot("nope\n"), null);
  }

  function test_parse_process_snapshot_skips_bad_rows() {
    var snap = MetricsLogic.parseProcessSnapshot("100.0\n1\t2\t3\t4\tok\nbadrow\n5\t6\t7\t8\tfine\n");
    verify(snap !== null);
    compare(snap.rows.length, 2);
    compare(snap.rows[0].name, "ok");
    compare(snap.rows[1].name, "fine");
  }

  function test_rank_processes_cpu_interval() {
    var prev = { time: 100.0, rows: [{ pid: 10, start: 5, cpu: 100, rssPages: 100, name: "a" }] };
    var curr = { time: 102.0, rows: [{ pid: 10, start: 5, cpu: 300, rssPages: 100, name: "a" }] };
    var ranked = MetricsLogic.rankProcesses(prev, curr, 100, 4096, 5, "cpu");
    compare(ranked.length, 1);
    compare(ranked[0].pid, 10);
    compare(ranked[0].cpu, 100);
    compare(ranked[0].rssBytes, 100 * 4096);
  }

  function test_rank_processes_new_pid_has_null_cpu() {
    var prev = { time: 100.0, rows: [] };
    var curr = { time: 102.0, rows: [{ pid: 11, start: 9, cpu: 50, rssPages: 20, name: "b" }] };
    var ranked = MetricsLogic.rankProcesses(prev, curr, 100, 4096, 5, "cpu");
    compare(ranked.length, 1);
    compare(ranked[0].cpu, null);
    compare(ranked[0].rssBytes, 20 * 4096);
  }

  function test_rank_processes_regressed_time_yields_null_cpu() {
    var prev = { time: 102.0, rows: [{ pid: 10, start: 5, cpu: 300, rssPages: 10, name: "a" }] };
    var curr = { time: 102.0, rows: [{ pid: 10, start: 5, cpu: 400, rssPages: 10, name: "a" }] };
    var ranked = MetricsLogic.rankProcesses(prev, curr, 100, 4096, 5, "cpu");
    compare(ranked[0].cpu, null);
  }

  function test_rank_processes_rss_sort_orders_by_bytes() {
    var prev = { time: 100.0, rows: [] };
    var curr = { time: 102.0, rows: [
      { pid: 30, start: 1, cpu: 10, rssPages: 10, name: "small" },
      { pid: 20, start: 1, cpu: 10, rssPages: 50, name: "big" },
      { pid: 10, start: 1, cpu: 10, rssPages: 50, name: "big2" }
    ] };
    var ranked = MetricsLogic.rankProcesses(prev, curr, 100, 4096, 5, "rss");
    compare(ranked.length, 3);
    compare(ranked[0].pid, 10);
    compare(ranked[1].pid, 20);
    compare(ranked[2].pid, 30);
  }

  function test_rank_processes_unknown_sort_falls_back_to_cpu() {
    var prev = { time: 100.0, rows: [{ pid: 1, start: 1, cpu: 0, rssPages: 10, name: "a" }] };
    var curr = { time: 102.0, rows: [{ pid: 1, start: 1, cpu: 200, rssPages: 10, name: "a" }] };
    var ranked = MetricsLogic.rankProcesses(prev, curr, 100, 4096, 5, "bogus");
    compare(ranked.length, 1);
    compare(ranked[0].cpu, 100);
  }

  function test_rank_processes_caps_five_and_breaks_ties_by_pid() {
    var rows = [];
    for (var i = 0; i < 7; i++) {
      rows.push({ pid: 100 + i, start: 1, cpu: 10 + i, rssPages: 10, name: "p" + i });
    }
    var prev = { time: 100.0, rows: rows.map(function (r) { return { pid: r.pid, start: 1, cpu: 0, rssPages: 10, name: r.name }; }) };
    var curr = { time: 110.0, rows: rows };
    var ranked = MetricsLogic.rankProcesses(prev, curr, 100, 4096, 5, "cpu");
    compare(ranked.length, 5);
    compare(ranked[0].pid, 106);
    compare(ranked[4].pid, 102);
  }

  function test_format_bytes() {
    compare(MetricsLogic.formatBytes(6.4 * 1024 * 1024 * 1024), "6.4 GB");
    compare(MetricsLogic.formatBytes(512), "512 B");
    compare(MetricsLogic.formatBytes(2048), "2 KB");
    compare(MetricsLogic.formatBytes(1.5 * 1024 * 1024), "1.5 MB");
    compare(MetricsLogic.formatBytes(null), null);
  }

  function test_format_rate() {
    compare(MetricsLogic.formatRate(1.2 * 1024 * 1024), "1.2 MB/s");
    compare(MetricsLogic.formatRate(180 * 1024), "180 KB/s");
    compare(MetricsLogic.formatRate(null), null);
  }

  function test_format_total() {
    compare(MetricsLogic.formatTotal(32768000 * 1024), "31 GB");
    compare(MetricsLogic.formatTotal(null), null);
  }

  function test_parse_uptime() {
    compare(MetricsLogic.parseUptime("62580.55 12345.6"), 62580);
    compare(MetricsLogic.parseUptime(""), null);
    compare(MetricsLogic.parseUptime(null), null);
    compare(MetricsLogic.parseUptime("abc def"), null);
  }

  function test_parse_temperature() {
    compare(MetricsLogic.parseTemperature("56000\n"), 56);
    compare(MetricsLogic.parseTemperature("abc"), null);
    compare(MetricsLogic.parseTemperature(""), null);
    compare(MetricsLogic.parseTemperature(null), null);
  }

  function test_pick_cpu_sensor() {
    compare(MetricsLogic.pickCpuSensor(["nvme", "coretemp", "BAT0"]), 1);
    compare(MetricsLogic.pickCpuSensor(["k10temp", "nvme"]), 0);
    compare(MetricsLogic.pickCpuSensor(["nvme", "BAT0"]), -1);
    compare(MetricsLogic.pickCpuSensor([]), -1);
    compare(MetricsLogic.pickCpuSensor(null), -1);
  }

  function test_format_uptime() {
    compare(MetricsLogic.formatUptime(62580), "17h 23m");
    compare(MetricsLogic.formatUptime(300), "5m");
    compare(MetricsLogic.formatUptime(40), "0m");
    compare(MetricsLogic.formatUptime(183600), "2d 3h");
    compare(MetricsLogic.formatUptime(null), null);
  }

  function test_should_sample() {
    compare(MetricsLogic.shouldSample(0), false);
    compare(MetricsLogic.shouldSample(1), true);
    compare(MetricsLogic.shouldSample(4), true);
    compare(MetricsLogic.shouldSample(-1), false);
    compare(MetricsLogic.shouldSample("2"), false);
    compare(MetricsLogic.shouldSample(NaN), false);
    compare(MetricsLogic.shouldSample(null), false);
  }
}
