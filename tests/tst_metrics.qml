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

  function test_parse_disk() {
    var result = MetricsLogic.parseDisk("Used 1B-blocks\n 100 400\n");
    compare(result.used, 100);
    compare(result.total, 400);
    compare(result.percent, 25);
    compare(MetricsLogic.parseDisk(""), null);
    compare(MetricsLogic.parseDisk(null), null);
    compare(MetricsLogic.parseDisk("Used 1B-blocks\n"), null);
  }

  function test_parse_top() {
    var entries = MetricsLogic.parseTop("ghostty 8.4\nquickshell 3.1\n\nniri 1.2\nfoot 0.5\n", 3);
    compare(entries.length, 3);
    compare(entries[0].name, "ghostty");
    compare(entries[0].cpu, 8.4);
    compare(entries[1].name, "quickshell");
    compare(entries[2].name, "niri");
    compare(MetricsLogic.parseTop("", 3), null);
    compare(MetricsLogic.parseTop(null, 3), null);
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
}
