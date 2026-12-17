#!/usr/bin/env bash
set -euo pipefail

if ! command -v wlr-randr >/dev/null 2>&1; then
  echo "MISSING_DEPENDENCY: wlr-randr is required to run display_arrangement_smoke.sh" >&2
  exit 1
fi

if ! command -v umbriel >/dev/null 2>&1; then
  echo "MISSING_DEPENDENCY: umbriel is required" >&2
  exit 1
fi

if ! command -v qs >/dev/null 2>&1; then
  echo "MISSING_DEPENDENCY: qs is required" >&2
  exit 1
fi

TMP_DIR="$(mktemp -d)"
XDG_RUNTIME_DIR="$TMP_DIR/runtime"
XDG_CONFIG_HOME="$TMP_DIR/config"
mkdir -p "$XDG_RUNTIME_DIR" "$XDG_CONFIG_HOME"
chmod 700 "$XDG_RUNTIME_DIR"

UMBRIEL_CFG="$TMP_DIR/umbriel.toml"
: > "$UMBRIEL_CFG"

cleanup() {
  for pidfile in "$TMP_DIR/qs.pid" "$TMP_DIR/umbriel.pid"; do
    if [ -f "$pidfile" ]; then
      pid="$(cat "$pidfile" || true)"
      if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
        kill "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
      fi
    fi
  done
  rm -rf "$TMP_DIR" 2>/dev/null || true
}
trap cleanup EXIT

export XDG_RUNTIME_DIR XDG_CONFIG_HOME GIO_USE_VFS=local
unset WAYLAND_DISPLAY DISPLAY UMBRIEL_SOCKET

dbus-run-session -- bash -c '
  set -euo pipefail
  WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=1 umbriel -c "'"$UMBRIEL_CFG"'" >"'"$TMP_DIR"'/umbriel.log" 2>&1 &
  UMBRIEL_PID=$!
  echo "$UMBRIEL_PID" > "'"$TMP_DIR"'/umbriel.pid"

  for _ in $(seq 1 50); do
    if ls "'"$XDG_RUNTIME_DIR"'"/wayland-* >/dev/null 2>&1 && ls "'"$XDG_RUNTIME_DIR"'"/umbriel-*.sock >/dev/null 2>&1; then
      break
    fi
    sleep 0.1
  done

  export WAYLAND_DISPLAY
  WAYLAND_DISPLAY="$(basename "$(ls -1 "'"$XDG_RUNTIME_DIR"'"/wayland-* | head -n 1)")"
  export UMBRIEL_SOCKET
  UMBRIEL_SOCKET="$(ls -1 "'"$XDG_RUNTIME_DIR"'"/umbriel-*.sock | head -n 1)"

  umbriel output-create ARRANGE-2 2560x1080@60 >/dev/null

  mkdir -p "'"$TMP_DIR"'/mod"
  ln -s "$PWD/shell/Displays.qml" "'"$TMP_DIR"'/mod/Displays.qml"
  ln -s "$PWD/shell/lib" "'"$TMP_DIR"'/mod/lib"
  cat > "'"$TMP_DIR"'/mod/qmldir" <<QMLDIR
module NoirShellTest
singleton Displays 1.0 Displays.qml
QMLDIR
  export NOIR_SHELL_MOD="'"$TMP_DIR"'/mod"

  qs -p tests/display_arrangement_harness.qml >"'"$TMP_DIR"'/qs.log" 2>&1 &
  HARNESS_PID=$!
  echo "$HARNESS_PID" > "'"$TMP_DIR"'/qs.pid"

  for _ in $(seq 1 60); do
    if qs ipc --pid "$HARNESS_PID" call arrangementTest state 2>/dev/null | grep -q "available.*true"; then
      break
    fi
    sleep 0.1
  done

  # 1. Preview move and revert
  res1="$(qs ipc --pid "$HARNESS_PID" call arrangementTest preview ARRANGE-2 0 720)"
  if [ "$res1" != "applying" ]; then
    echo "Preview 1 failed: $res1" >&2
    qs ipc --pid "$HARNESS_PID" call arrangementTest state >&2 || true
    cat "'"$TMP_DIR"'/qs.log" >&2 || true
    exit 1
  fi
  sleep 1
  qs ipc --pid "$HARNESS_PID" call arrangementTest revert >/dev/null
  sleep 1

  # 2. Second apply with keep
  res2="$(qs ipc --pid "$HARNESS_PID" call arrangementTest preview ARRANGE-2 0 720)"
  if [ "$res2" != "applying" ]; then
    echo "Preview 2 failed: $res2" >&2
    qs ipc --pid "$HARNESS_PID" call arrangementTest state >&2 || true
    exit 1
  fi
  sleep 1
  qs ipc --pid "$HARNESS_PID" call arrangementTest keep >/dev/null
  sleep 0.5

  umbriel outputs --json | python3 -c "
import sys, json
outs = json.load(sys.stdin)
by_name = {o[\"name\"]: o for o in outs}
assert by_name[\"ARRANGE-2\"][\"position\"] == {\"x\": 0, \"y\": 720}, by_name
"
  echo "DISPLAY_ARRANGEMENT_OK"
'
