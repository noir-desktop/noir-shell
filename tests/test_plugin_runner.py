"""Runner tests for shell/scripts/plugin-host.py (stdlib only)."""
import json
import os
from pathlib import Path
import shutil
import stat
import subprocess
import tempfile
import unittest

HELPER = os.path.join(os.path.dirname(__file__), "..", "shell", "scripts", "plugin-host.py")
FIXTURES = os.path.join(os.path.dirname(__file__), "fixtures", "plugins")


def run_helper(*args, env=None, input_bytes=None, timeout=10):
    merged = dict(os.environ)
    if env:
        merged.update(env)
    proc = subprocess.run(
        ["python3", HELPER, *args],
        input=input_bytes,
        capture_output=True,
        timeout=timeout,
        env=merged,
    )
    return proc


class DiscoverTest(unittest.TestCase):
    def test_fixture_discovers(self):
        proc = run_helper("discover", "--dir", FIXTURES)
        self.assertEqual(proc.returncode, 0, proc.stderr.decode())
        entries = json.loads(proc.stdout.decode())
        by_id = {e["id"]: e for e in entries}
        self.assertIn("local.counter", by_id)
        entry = by_id["local.counter"]
        self.assertTrue(entry["ok"], entry)
        self.assertEqual(entry["name"], "Counter")

    def test_surfaces(self):
        fixture = Path(__file__).parent / "fixtures" / "plugin-surfaces.js"
        cases = json.loads(fixture.read_text().split("var cases = ", 1)[1].strip().rstrip(";"))
        with tempfile.TemporaryDirectory() as tmp:
            plugin = Path(tmp) / "counter"
            shutil.copytree(Path(FIXTURES) / "counter", plugin)
            (plugin / "Plugin.qml").write_text("import QtQuick\nQtObject {}\n")
            manifest = plugin / "manifest.json"
            base = json.loads(manifest.read_text())
            base.pop("refreshSeconds", None)
            for extra, surfaces, error in cases:
                with self.subTest(extra=extra):
                    manifest.write_text(json.dumps({**base, **extra}))
                    record = json.loads(run_helper("discover", "--dir", tmp).stdout)[0]
                    self.assertEqual(record["error"], error)
                    self.assertEqual(record["ok"], not error)
                    self.assertEqual(record.get("surfaces"), surfaces)

    def test_rejects_bad_manifest(self):
        with tempfile.TemporaryDirectory() as tmp:
            os.mkdir(os.path.join(tmp, "good"))
            with open(os.path.join(tmp, "good", "manifest.json"), "w") as handle:
                handle.write('{"apiVersion":1,"id":"good","name":"Good","version":"1.0","icon":"package"}')
            with open(os.path.join(tmp, "good", "run"), "w") as handle:
                handle.write("#!/bin/sh\necho '{}'\n")
            os.chmod(os.path.join(tmp, "good", "run"), 0o755)
            os.mkdir(os.path.join(tmp, "bad"))
            with open(os.path.join(tmp, "bad", "manifest.json"), "w") as handle:
                handle.write('{"apiVersion":2,"id":"bad","name":"Bad","version":"1.0"}')
            with open(os.path.join(tmp, "bad", "run"), "w") as handle:
                handle.write("#!/bin/sh\necho '{}'\n")
            os.chmod(os.path.join(tmp, "bad", "run"), 0o755)
            proc = run_helper("discover", "--dir", tmp)
            self.assertEqual(proc.returncode, 0)
            entries = json.loads(proc.stdout.decode())
            by_id = {e["id"]: e for e in entries}
            self.assertTrue(by_id["local.good"]["ok"])
            self.assertFalse(by_id["local.bad"]["ok"])

    def test_native_qml_plugin_discovery(self):
        with tempfile.TemporaryDirectory() as tmp:
            plugin = Path(tmp) / "native"
            plugin.mkdir()
            (plugin / "manifest.json").write_text(json.dumps({
                "apiVersion": 1, "id": "native", "name": "Native",
                "version": "1", "icon": "package", "kind": "qml",
            }))
            (plugin / "Plugin.qml").write_text("import QtQuick\nQtObject {}\n")
            records = json.loads(run_helper("discover", "--dir", tmp).stdout)
            self.assertTrue(records[0]["ok"], records)
            self.assertEqual(records[0]["kind"], "qml")
            (plugin / "Plugin.qml").unlink()
            self.assertFalse(json.loads(run_helper("discover", "--dir", tmp).stdout)[0]["ok"])

    def test_qml_widget_surfaces(self):
        with tempfile.TemporaryDirectory() as tmp:
            plugin = Path(tmp) / "widget"
            plugin.mkdir()
            (plugin / "Plugin.qml").write_text("import QtQuick\nQtObject {}\n")
            for surfaces, error in [(["widgets"], ""), (["bar", "widgets"], "")]:
                with self.subTest(surfaces=surfaces):
                    (plugin / "manifest.json").write_text(json.dumps({
                        "apiVersion": 1, "id": "widget", "name": "Widget",
                        "version": "1", "icon": "package", "kind": "qml",
                        "surfaces": surfaces,
                    }))
                    record = json.loads(run_helper("discover", "--dir", tmp).stdout)[0]
                    self.assertEqual(record["error"], error)
                    self.assertEqual(record["ok"], not error)
                    if not error:
                        self.assertEqual(record["surfaces"], surfaces)

    def test_native_launcher_requires_run(self):
        with tempfile.TemporaryDirectory() as tmp:
            plugin = Path(tmp) / "widget"
            plugin.mkdir()
            (plugin / "manifest.json").write_text(json.dumps({
                "apiVersion": 1, "id": "widget", "name": "Widget",
                "version": "1", "icon": "package", "kind": "qml",
                "surfaces": ["bar", "launcher", "widgets"],
            }))
            (plugin / "Plugin.qml").write_text("import QtQuick\nQtObject {}\n")
            record = json.loads(run_helper("discover", "--dir", tmp).stdout)[0]
            self.assertEqual(record["error"], "not executable")
            self.assertFalse(record["ok"])
            (plugin / "Plugin.qml").unlink()
            record = json.loads(run_helper("discover", "--dir", tmp).stdout)[0]
            self.assertEqual(record["error"], "invalid native entry")
            (plugin / "Plugin.qml").write_text("import QtQuick\nQtObject {}\n")
            run = plugin / "run"
            run.write_text("#!/bin/sh\necho '{\"items\": []}'\n")
            run.chmod(0o755)
            record = json.loads(run_helper("discover", "--dir", tmp).stdout)[0]
            self.assertTrue(record["ok"], record)
            self.assertEqual(record["surfaces"], ["bar", "launcher", "widgets"])

    def test_missing_icon_rejected(self):
        with tempfile.TemporaryDirectory() as tmp:
            os.mkdir(os.path.join(tmp, "noicon"))
            with open(os.path.join(tmp, "noicon", "manifest.json"), "w") as handle:
                handle.write('{"apiVersion":1,"id":"noicon","name":"No Icon","version":"1.0"}')
            with open(os.path.join(tmp, "noicon", "run"), "w") as handle:
                handle.write("#!/bin/sh\necho '{}'\n")
            os.chmod(os.path.join(tmp, "noicon", "run"), 0o755)
            proc = run_helper("discover", "--dir", tmp)
            self.assertEqual(proc.returncode, 0)
            entries = json.loads(proc.stdout.decode())
            self.assertFalse(entries[0]["ok"])
            self.assertEqual(entries[0]["error"], "invalid icon")

    def test_unknown_icon_rejected(self):
        with tempfile.TemporaryDirectory() as tmp:
            os.mkdir(os.path.join(tmp, "weird"))
            with open(os.path.join(tmp, "weird", "manifest.json"), "w") as handle:
                handle.write('{"apiVersion":1,"id":"weird","name":"Weird","version":"1.0","icon":"nope-not-real"}')
            with open(os.path.join(tmp, "weird", "run"), "w") as handle:
                handle.write("#!/bin/sh\necho '{}'\n")
            os.chmod(os.path.join(tmp, "weird", "run"), 0o755)
            proc = run_helper("discover", "--dir", tmp)
            self.assertEqual(proc.returncode, 0)
            entries = json.loads(proc.stdout.decode())
            self.assertFalse(entries[0]["ok"])
            self.assertEqual(entries[0]["error"], "unknown icon")

    def test_symlinked_plugin_loads_and_runs(self):
        with tempfile.TemporaryDirectory() as tmp:
            src = os.path.join(tmp, "src")
            os.mkdir(src)
            with open(os.path.join(src, "manifest.json"), "w") as handle:
                handle.write('{"apiVersion":1,"id":"linked","name":"Linked","version":"1.0","icon":"package"}')
            with open(os.path.join(src, "run"), "w") as handle:
                handle.write('#!/bin/sh\necho \'{"title":"Linked"}\'\n')
            os.chmod(os.path.join(src, "run"), 0o755)
            plugins = os.path.join(tmp, "plugins")
            os.mkdir(plugins)
            os.symlink(src, os.path.join(plugins, "linked"))
            proc = run_helper("discover", "--dir", plugins)
            self.assertEqual(proc.returncode, 0)
            entries = json.loads(proc.stdout.decode())
            self.assertTrue(entries[0]["ok"], entries)
            self.assertEqual(entries[0]["id"], "local.linked")
            invoked = run_helper("invoke", "--dir", os.path.join(plugins, "linked"), "--action", "refresh")
            self.assertEqual(invoked.returncode, 0, invoked.stderr.decode())
            self.assertEqual(json.loads(invoked.stdout.decode())["title"], "Linked")

    def test_dangling_link_is_unavailable(self):
        with tempfile.TemporaryDirectory() as tmp:
            os.symlink(os.path.join(tmp, "gone"), os.path.join(tmp, "ghost"))
            proc = run_helper("discover", "--dir", tmp)
            self.assertEqual(proc.returncode, 0)
            entries = json.loads(proc.stdout.decode())
            self.assertFalse(entries[0]["ok"])
            self.assertEqual(entries[0]["error"], "invalid path")
            invoked = run_helper("invoke", "--dir", os.path.join(tmp, "ghost"), "--action", "refresh")
            self.assertNotEqual(invoked.returncode, 0)

    def test_manifest_size_bound(self):
        with tempfile.TemporaryDirectory() as tmp:
            os.mkdir(os.path.join(tmp, "big"))
            with open(os.path.join(tmp, "big", "manifest.json"), "w") as handle:
                handle.write('{"apiVersion":1,"id":"big","name":"' + "x" * 9000 + '","version":"1.0"}')
            with open(os.path.join(tmp, "big", "run"), "w") as handle:
                handle.write("#!/bin/sh\necho '{}'\n")
            os.chmod(os.path.join(tmp, "big", "run"), 0o755)
            proc = run_helper("discover", "--dir", tmp)
            entries = json.loads(proc.stdout.decode())
            self.assertFalse(entries[0]["ok"])

    def test_run_must_be_user_executable(self):
        with tempfile.TemporaryDirectory() as tmp:
            os.mkdir(os.path.join(tmp, "plain"))
            with open(os.path.join(tmp, "plain", "manifest.json"), "w") as handle:
                handle.write('{"apiVersion":1,"id":"plain","name":"Plain","version":"1.0","icon":"package"}')
            with open(os.path.join(tmp, "plain", "run"), "w") as handle:
                handle.write("#!/bin/sh\necho '{}'\n")
            proc = run_helper("discover", "--dir", tmp)
            entries = json.loads(proc.stdout.decode())
            self.assertFalse(entries[0]["ok"])
            self.assertEqual(entries[0]["error"], "not executable")

    def test_reserved_settings_id_is_rejected(self):
        with tempfile.TemporaryDirectory() as tmp:
            for slug in ("config", "plugins", "themes"):
                plugin = os.path.join(tmp, slug)
                os.mkdir(plugin)
                with open(os.path.join(plugin, "manifest.json"), "w") as handle:
                    json.dump({"apiVersion": 1, "id": slug, "name": slug,
                               "version": "1", "icon": "package"}, handle)
                run = os.path.join(plugin, "run")
                with open(run, "w") as handle:
                    handle.write("#!/bin/sh\necho '{}'\n")
                os.chmod(run, 0o755)
            entries = json.loads(run_helper("discover", "--dir", tmp).stdout)
            for entry in entries:
                self.assertFalse(entry["ok"])
                self.assertEqual(entry["error"], "reserved settings id")


@unittest.skipUnless(shutil.which("qs"), "Quickshell is required for the host queue test")
class HostQueueTest(unittest.TestCase):
    def test_refreshes_keep_responses_with_their_own_plugin(self):
        shell = Path(__file__).resolve().parents[1] / "shell"
        with tempfile.TemporaryDirectory() as tmp:
            profile = Path(tmp)
            for directory in ("runtime", "config/noir-shell/plugins", "cache", "state"):
                (profile / directory).mkdir(parents=True, mode=0o700)
            plugins = profile / "config/noir-shell/plugins"
            for name in ("alpha", "beta"):
                plugin = plugins / name
                plugin.mkdir()
                (plugin / "manifest.json").write_text(json.dumps({
                    "apiVersion": 1, "id": name, "name": name,
                    "version": "1", "icon": "package",
                }))
                run = plugin / "run"
                run.write_text("#!/usr/bin/env python3\nimport json\n"
                               f"print(json.dumps({{'title': {name!r}}}))\n")
                run.chmod(0o755)
            (plugins.parent / "config.json").write_text(json.dumps({
                "plugins": {"enabled": {"local.alpha": True, "local.beta": True}},
            }))
            shutil.copytree(shell, profile / "shell", symlinks=True)
            (profile / "vendor").symlink_to(shell.parent / "vendor", target_is_directory=True)
            (profile / "shell/shell.qml").write_text("""
import QtQuick
import Quickshell
ShellRoot {
  Component.onCompleted: PluginHost.start()
  Timer {
    interval: 50
    repeat: true
    running: true
    onTriggered: {
      if (PluginHost.localEnabledIds.length !== 2) return;
      stop();
      PluginHost.refreshLocal("local.alpha", "refresh");
      PluginHost.refreshLocal("local.beta", "refresh");
    }
  }
  Timer {
    interval: 100
    repeat: true
    running: true
    onTriggered: {
      if (PluginHost.invokeRunning || PluginHost.invokeQueue.length !== 0) return;
      if (!PluginHost.localData["local.alpha"] && !PluginHost.localData["local.beta"]) return;
      console.log("QUEUE_RESULT", JSON.stringify(PluginHost.localData));
      Qt.quit();
    }
  }
}
""")
            env = dict(os.environ, QT_QPA_PLATFORM="offscreen",
                       XDG_RUNTIME_DIR=str(profile / "runtime"),
                       XDG_CONFIG_HOME=str(profile / "config"),
                       XDG_CACHE_HOME=str(profile / "cache"),
                       XDG_STATE_HOME=str(profile / "state"),
                       PATH="/usr/bin:/bin:" + os.environ["PATH"])
            env.pop("WAYLAND_DISPLAY", None)
            env.pop("DISPLAY", None)
            env.pop("UMBRIEL_SOCKET", None)
            result = subprocess.run(
                ["qs", "-p", str(profile / "shell")], env=env,
                capture_output=True, text=True, timeout=10, check=False,
            )
            output = result.stdout + result.stderr
            self.assertEqual(result.returncode, 0, output)
            line = next(line for line in output.splitlines() if "QUEUE_RESULT " in line)
            data = json.loads(line.split("QUEUE_RESULT ", 1)[1])
            self.assertEqual(set(data), {"local.alpha", "local.beta"})
            self.assertEqual(data["local.alpha"]["title"], "alpha")
            self.assertEqual(data["local.beta"]["title"], "beta")

    def test_native_service_lifecycle(self):
        shell = Path(__file__).resolve().parents[1] / "shell"
        with tempfile.TemporaryDirectory() as tmp:
            profile = Path(tmp)
            for directory in ("runtime", "config/noir-shell/plugins/native", "cache", "state"):
                (profile / directory).mkdir(parents=True, mode=0o700)
            plugin = profile / "config/noir-shell/plugins/native"
            (plugin / "manifest.json").write_text(json.dumps({
                "apiVersion": 1, "id": "native", "name": "Native", "version": "1",
                "icon": "package", "kind": "qml",
            }))
            (plugin / "Plugin.qml").write_text("""
import QtQuick
import Quickshell
Scope {
  required property string pluginVersion
  required property var theme
  required property string configDir
  Component.onCompleted: console.log("NATIVE_STARTED")
  Component.onDestruction: console.log("NATIVE_STOPPED")
}
""")
            shutil.copytree(shell, profile / "shell", symlinks=True)
            (profile / "vendor").symlink_to(shell.parent / "vendor", target_is_directory=True)
            (profile / "shell/shell.qml").write_text("""
import QtQuick
import Quickshell
ShellRoot {
  property int step: 0
  Component.onCompleted: { PluginHost.start(); PluginHost.rescan(); }
  Timer {
    interval: 100
    repeat: true
    running: true
    onTriggered: {
      if (step === 0 && PluginHost.localPlugins.length === 1) {
        if (PluginHost.nativeFor("local.native")) throw Error("Started while disabled");
        step = 1;
        PluginHost.setEnabled("local.native", true);
      } else if (step === 1 && PluginHost.nativeFor("local.native")) {
        step = 2;
        PluginHost.setEnabled("local.native", false);
      } else if (step === 2 && !PluginHost.nativeFor("local.native")) {
        stop();
        console.log("NATIVE_TEST_OK");
        Qt.callLater(Qt.quit);
      }
    }
  }
}
""")
            env = dict(os.environ, QT_QPA_PLATFORM="offscreen",
                       XDG_RUNTIME_DIR=str(profile / "runtime"),
                       XDG_CONFIG_HOME=str(profile / "config"),
                       XDG_CACHE_HOME=str(profile / "cache"),
                       XDG_STATE_HOME=str(profile / "state"),
                       PATH="/usr/bin:/bin:" + os.environ["PATH"])
            env.pop("WAYLAND_DISPLAY", None)
            env.pop("DISPLAY", None)
            env.pop("UMBRIEL_SOCKET", None)
            result = subprocess.run(
                ["qs", "-p", str(profile / "shell")], env=env,
                capture_output=True, text=True, timeout=10, check=False,
            )
            output = result.stdout + result.stderr
            self.assertEqual(result.returncode, 0, output)
            self.assertIn("NATIVE_TEST_OK", output)
            self.assertEqual(output.count("NATIVE_STARTED"), 1, output)
            self.assertEqual(output.count("NATIVE_STOPPED"), 1, output)


class InvokeTest(unittest.TestCase):
    def test_settings_are_added_to_adapter_request(self):
        with tempfile.TemporaryDirectory() as tmp:
            plugin = os.path.join(tmp, "echo")
            os.mkdir(plugin)
            with open(os.path.join(plugin, "manifest.json"), "w") as handle:
                json.dump({"apiVersion": 1, "id": "echo", "name": "Echo",
                           "version": "1", "icon": "package"}, handle)
            run = os.path.join(plugin, "run")
            with open(run, "w") as handle:
                handle.write("#!/usr/bin/env python3\n"
                           "import json, sys\n"
                           "request=json.loads(sys.stdin.read())\n"
                           "print(json.dumps({'title': str(request['settings']['count'])}))\n")
            os.chmod(run, 0o755)
            settings = json.dumps({"count": 3})
            result = run_helper("invoke", "--dir", plugin, "--action", "refresh",
                                "--settings", settings)
            self.assertEqual(result.returncode, 0, result.stderr.decode())
            self.assertEqual(json.loads(result.stdout)["title"], "3")
            for bad in ("[]", "x" * 4097):
                result = run_helper("invoke", "--dir", plugin, "--action", "refresh",
                                    "--settings", bad)
                self.assertNotEqual(result.returncode, 0)
    def test_countdown_response(self):
        with tempfile.TemporaryDirectory() as tmp:
            plugin = os.path.join(tmp, "counter")
            os.mkdir(plugin)
            with open(os.path.join(plugin, "manifest.json"), "w") as handle:
                json.dump({"apiVersion": 1, "id": "counter", "name": "Counter",
                           "version": "1", "icon": "package", "refreshSeconds": 30,
                           "background": True}, handle)
            run = os.path.join(plugin, "run")
            with open(run, "w") as handle:
                handle.write("#!/bin/sh\necho '{\"title\": \"Focus\", \"deadlineMs\": 61000, \"durationMs\": 60000, \"remainingMs\": 30000}'\n")
            os.chmod(run, 0o755)
            discovered = json.loads(run_helper("discover", "--dir", tmp).stdout)
            self.assertTrue(discovered[0]["background"])
            result = run_helper("invoke", "--dir", plugin, "--action", "refresh")
            data = json.loads(result.stdout)
            self.assertEqual(data["deadlineMs"], 61000)
            self.assertEqual(data["durationMs"], 60000)
            self.assertEqual(data["remainingMs"], 30000)

    def test_counter_increment_persists_in_profile(self):
        with tempfile.TemporaryDirectory() as tmp:
            state = os.path.join(tmp, "count.txt")
            env = {"NOIR_COUNTER_STATE": state}
            fixture = os.path.join(FIXTURES, "counter")
            first = run_helper("invoke", "--dir", fixture, "--action", "refresh", env=env)
            self.assertEqual(first.returncode, 0, first.stderr.decode())
            self.assertEqual(json.loads(first.stdout.decode())["title"], "Count 0")
            inc = run_helper("invoke", "--dir", fixture, "--action", "increment", env=env)
            self.assertEqual(inc.returncode, 0, inc.stderr.decode())
            self.assertEqual(json.loads(inc.stdout.decode())["title"], "Count 1")
            with open(state) as handle:
                self.assertEqual(handle.read().strip(), "1")
            second = run_helper("invoke", "--dir", fixture, "--action", "refresh", env=env)
            self.assertEqual(json.loads(second.stdout.decode())["title"], "Count 1")

    def test_invalid_json_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            os.mkdir(os.path.join(tmp, "broken"))
            with open(os.path.join(tmp, "broken", "manifest.json"), "w") as handle:
                handle.write('{"apiVersion":1,"id":"broken","name":"Broken","version":"1.0","icon":"package"}')
            with open(os.path.join(tmp, "broken", "run"), "w") as handle:
                handle.write("#!/bin/sh\necho 'not json'\n")
            os.chmod(os.path.join(tmp, "broken", "run"), 0o755)
            proc = run_helper("invoke", "--dir", os.path.join(tmp, "broken"), "--action", "refresh")
            self.assertNotEqual(proc.returncode, 0)

    def test_timeout_kills_adapter(self):
        with tempfile.TemporaryDirectory() as tmp:
            os.mkdir(os.path.join(tmp, "slow"))
            with open(os.path.join(tmp, "slow", "manifest.json"), "w") as handle:
                handle.write('{"apiVersion":1,"id":"slow","name":"Slow","version":"1.0","icon":"package"}')
            with open(os.path.join(tmp, "slow", "run"), "w") as handle:
                handle.write("#!/bin/sh\nsleep 30\n")
            os.chmod(os.path.join(tmp, "slow", "run"), 0o755)
            proc = run_helper("invoke", "--dir", os.path.join(tmp, "slow"), "--action", "refresh", timeout=15)
            self.assertNotEqual(proc.returncode, 0)
            self.assertIn("timed out", proc.stderr.decode())

    def test_term_cancels_adapter_group(self):
        import signal as _signal
        import time as _time

        with tempfile.TemporaryDirectory() as tmp:
            os.mkdir(os.path.join(tmp, "trap"))
            with open(os.path.join(tmp, "trap", "manifest.json"), "w") as handle:
                handle.write('{"apiVersion":1,"id":"trap","name":"Trap","version":"1.0","icon":"package"}')
            with open(os.path.join(tmp, "trap", "run"), "w") as handle:
                handle.write("#!/bin/sh\nsleep 30\n")
            os.chmod(os.path.join(tmp, "trap", "run"), 0o755)
            proc = subprocess.Popen(
                ["python3", HELPER, "invoke", "--dir", os.path.join(tmp, "trap"), "--action", "refresh"],
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
            )
            _time.sleep(1.0)
            proc.send_signal(_signal.SIGTERM)
            out, err = proc.communicate(timeout=10)
            self.assertNotEqual(proc.returncode, 0)
            self.assertEqual(out, b"")
            leftovers = subprocess.run(
                ["pgrep", "-f", "trap/run"], capture_output=True
            )
            self.assertEqual(leftovers.stdout, b"")

    def test_stdout_cap(self):
        with tempfile.TemporaryDirectory() as tmp:
            os.mkdir(os.path.join(tmp, "huge"))
            with open(os.path.join(tmp, "huge", "manifest.json"), "w") as handle:
                handle.write('{"apiVersion":1,"id":"huge","name":"Huge","version":"1.0","icon":"package"}')
            with open(os.path.join(tmp, "huge", "run"), "w") as handle:
                handle.write("#!/bin/sh\nhead -c 40000 /dev/zero | tr '\\0' 'x'\n")
            os.chmod(os.path.join(tmp, "huge", "run"), 0o755)
            proc = run_helper("invoke", "--dir", os.path.join(tmp, "huge"), "--action", "refresh", timeout=15)
            self.assertNotEqual(proc.returncode, 0)


if __name__ == "__main__":
    unittest.main()

class LauncherContractTest(unittest.TestCase):
    def test_query_and_activate(self):
        plugin = str(Path(FIXTURES) / "launcher-counter")
        query = run_helper("launcher-query", "--dir", plugin, "--query", "cl",
                           "--limit", "8", "--settings", '{"k":"v"}')
        self.assertEqual(query.returncode, 0, query.stderr)
        self.assertEqual(json.loads(query.stdout)["items"][0]["title"], "cl:8:v")
        for action, expected in [
            ("open", {"ok": True, "close": True}),
            ("delete", {"ok": True, "close": False}),
            ("fail", {"ok": False, "close": True, "message": "nope"}),
        ]:
            proc = run_helper("launcher-activate", "--dir", plugin, "--query", "cl",
                              "--item-id", "counter", "--action-id", action)
            self.assertEqual(proc.returncode, 0, proc.stderr)
            self.assertEqual(json.loads(proc.stdout), expected)

    def test_query_that_looks_like_option(self):
        plugin = str(Path(FIXTURES) / "launcher-counter")
        proc = run_helper("launcher-query", "--dir", plugin, "--query", "--settings", "--limit", "8")
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertEqual(json.loads(proc.stdout)["items"][0]["title"], "--settings:8:")

    def test_informational_item_without_actions(self):
        with tempfile.TemporaryDirectory() as tmp:
            plugin = Path(tmp) / "launcher-counter"
            shutil.copytree(Path(FIXTURES) / "launcher-counter", plugin)
            response = {"items": [{"id": "info", "title": "No results", "actions": []}]}
            (plugin / "run").write_text("#!/usr/bin/env python3\nprint(" + repr(json.dumps(response)) + ")\n")
            proc = run_helper("launcher-query", "--dir", str(plugin), "--query", "", "--limit", "8")
            self.assertEqual(proc.returncode, 0, proc.stderr)
            self.assertEqual(json.loads(proc.stdout), response)

    def test_invalid_responses(self):
        item = {"id": "x", "title": "Title", "actions": [{"id": "open", "label": "Open"}]}
        cases = [
            ({"items": [dict(item, id=str(i)) for i in range(51)]}, "too many items"),
            ({"items": [item, item]}, "duplicate item id"),
            ({"items": [dict(item, title=None)]}, "invalid item"),
            ({"items": [dict(item, id="x" * 129)]}, "invalid item"),
            ({"items": [dict(item, title="bad\n")]}, "invalid item"),
            ({"items": [dict(item, icon="unknown-icon")]}, "invalid item"),
            ({"items": {}}, "invalid response"),
            ({"items": [dict(item, actions=item["actions"] * 5)]}, "too many actions"),
        ]
        for flag in ("primary", "destructive"):
            cases.append(({"items": [dict(item, actions=[
                {"id": "open", "label": "Open", flag: True},
                {"id": "delete", "label": "Delete", flag: True},
            ])]}, "multiple " + flag + " actions"))
        with tempfile.TemporaryDirectory() as tmp:
            plugin = Path(tmp) / "launcher-counter"
            shutil.copytree(Path(FIXTURES) / "launcher-counter", plugin)
            for response, error in cases:
                with self.subTest(error=error):
                    (plugin / "run").write_text("#!/usr/bin/env python3\nprint(" + repr(json.dumps(response)) + ")\n")
                    proc = run_helper("launcher-query", "--dir", str(plugin), "--query", "", "--limit", "8")
                    self.assertEqual(proc.returncode, 1)
                    self.assertEqual(proc.stdout, b"")
                    self.assertEqual(proc.stderr.decode().strip(), "error: " + error)

class DiscoverNoirUiLinkTest(unittest.TestCase):
    def setUp(self):
        fixture = tempfile.TemporaryDirectory()
        self.addCleanup(fixture.cleanup)
        self.root = Path(fixture.name)
        self.plugins = self.root / "plugins"
        self.plugins.mkdir()
        self.shell = self.root / "shell"
        nui = self.shell / "vendor" / "noir-ui" / "qml"
        nui.mkdir(parents=True)
        (nui / "qmldir").write_text("singleton Tokens 1.0 Tokens.qml\n")
        (self.shell / "ui").symlink_to(self.shell / "vendor" / "noir-ui" / "qml")

    def write_plugin(self, slug, kind):
        plugindir = self.plugins / slug
        plugindir.mkdir()
        manifest = {"apiVersion": 1, "id": slug, "name": slug,
                    "version": "1.0", "icon": "package", "kind": kind,
                    "surfaces": ["bar"]}
        (plugindir / "manifest.json").write_text(json.dumps(manifest))
        if kind == "qml":
            (plugindir / "Plugin.qml").write_text("import QtQuick\nItem {}\n")
        else:
            run = plugindir / "run"
            run.write_text("#!/bin/sh\nexit 0\n")
            run.chmod(0o755)
        return plugindir

    def discover(self, *extra):
        proc = run_helper("discover", "--dir", str(self.plugins), *extra)
        self.assertEqual(proc.returncode, 0, proc.stderr.decode())
        return json.loads(proc.stdout.decode())

    def test_qml_plugin_gets_noir_ui_link(self):
        plugindir = self.write_plugin("widget", "qml")
        entries = self.discover("--shell-dir", str(self.shell))
        self.assertTrue([e for e in entries if e["id"] == "local.widget" and e["ok"]])
        link = plugindir / "noir-ui"
        self.assertTrue(link.is_symlink())
        self.assertEqual(os.path.realpath(link),
                         os.path.realpath(self.shell / "vendor" / "noir-ui"))

    def test_second_discover_keeps_link(self):
        plugindir = self.write_plugin("widget", "qml")
        self.discover("--shell-dir", str(self.shell))
        first = os.path.realpath(plugindir / "noir-ui")
        self.discover("--shell-dir", str(self.shell))
        link = plugindir / "noir-ui"
        self.assertTrue(link.is_symlink())
        self.assertEqual(os.path.realpath(link), first)

    def test_adapter_plugin_untouched(self):
        plugindir = self.write_plugin("tool", "adapter")
        self.discover("--shell-dir", str(self.shell))
        self.assertFalse((plugindir / "noir-ui").exists())

    def test_real_directory_wins(self):
        plugindir = self.write_plugin("widget", "qml")
        owned = plugindir / "noir-ui"
        owned.mkdir()
        (owned / "marker").write_text("mine")
        self.discover("--shell-dir", str(self.shell))
        self.assertFalse(owned.is_symlink())
        self.assertEqual((owned / "marker").read_text(), "mine")

    def test_stale_link_repointed(self):
        plugindir = self.write_plugin("widget", "qml")
        (plugindir / "noir-ui").symlink_to(self.root)
        self.discover("--shell-dir", str(self.shell))
        link = plugindir / "noir-ui"
        self.assertTrue(link.is_symlink())
        self.assertEqual(os.path.realpath(link),
                         os.path.realpath(self.shell / "vendor" / "noir-ui"))

    def test_missing_shell_noir_ui_leaves_no_link(self):
        plugindir = self.write_plugin("widget", "qml")
        entries = self.discover("--shell-dir", str(self.root / "noshell"))
        self.assertTrue([e for e in entries if e["id"] == "local.widget" and e["ok"]])
        self.assertFalse((plugindir / "noir-ui").exists())

    def test_vendor_fallback_without_ui_link(self):
        shell = self.root / "plain"
        nui = shell / "vendor" / "noir-ui" / "qml"
        nui.mkdir(parents=True)
        (nui / "qmldir").write_text("singleton Tokens 1.0 Tokens.qml\n")
        plugindir = self.write_plugin("widget", "qml")
        self.discover("--shell-dir", str(shell))
        link = plugindir / "noir-ui"
        self.assertTrue(link.is_symlink())
        self.assertEqual(os.path.realpath(link),
                         os.path.realpath(shell / "vendor" / "noir-ui"))

    def test_no_shell_dir_leaves_no_link(self):
        plugindir = self.write_plugin("widget", "qml")
        entries = self.discover()
        self.assertTrue([e for e in entries if e["id"] == "local.widget" and e["ok"]])
        self.assertFalse((plugindir / "noir-ui").exists())

    def test_invalid_requests(self):
        plugin = str(Path(FIXTURES) / "launcher-counter")
        for query, limit, error in [("x" * 201, "8", "invalid query"),
                                    ("", "0", "invalid limit"), ("", "51", "invalid limit")]:
            proc = run_helper("launcher-query", "--dir", plugin, "--query", query, "--limit", limit)
            self.assertEqual(proc.returncode, 1)
            self.assertEqual(proc.stderr.decode().strip(), "error: " + error)
        proc = run_helper("launcher-query", "--dir", str(Path(FIXTURES) / "counter"), "--query", "", "--limit", "8")
        self.assertEqual(proc.stderr.decode().strip(), "error: surface not enabled")

    def test_native_qml_launcher_query_and_activate(self):
        with tempfile.TemporaryDirectory() as tmp:
            plugin = Path(tmp) / "launcher-counter"
            shutil.copytree(Path(FIXTURES) / "launcher-counter", plugin)
            manifest = json.loads((plugin / "manifest.json").read_text())
            manifest["kind"] = "qml"
            manifest["surfaces"] = ["bar", "launcher", "widgets"]
            (plugin / "manifest.json").write_text(json.dumps(manifest))
            (plugin / "Plugin.qml").write_text("import QtQuick\nQtObject {}\n")
            query = run_helper("launcher-query", "--dir", str(plugin), "--query", "cl", "--limit", "8")
            self.assertEqual(query.returncode, 0, query.stderr)
            self.assertEqual(json.loads(query.stdout)["items"][0]["title"], "cl:8:")
            proc = run_helper("launcher-activate", "--dir", str(plugin), "--query", "cl",
                              "--item-id", "counter", "--action-id", "open")
            self.assertEqual(proc.returncode, 0, proc.stderr)
            self.assertEqual(json.loads(proc.stdout), {"ok": True, "close": True})

    def test_native_qml_without_launcher_rejected(self):
        with tempfile.TemporaryDirectory() as tmp:
            plugin = Path(tmp) / "widget"
            plugin.mkdir()
            (plugin / "manifest.json").write_text(json.dumps({
                "apiVersion": 1, "id": "widget", "name": "Widget",
                "version": "1", "icon": "package", "kind": "qml",
                "surfaces": ["bar", "widgets"],
            }))
            (plugin / "Plugin.qml").write_text("import QtQuick\nQtObject {}\n")
            proc = run_helper("launcher-query", "--dir", str(plugin), "--query", "", "--limit", "8")
            self.assertEqual(proc.returncode, 1)
            self.assertEqual(proc.stderr.decode().strip(), "error: surface not enabled")
