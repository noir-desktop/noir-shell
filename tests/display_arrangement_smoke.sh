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

UMBRIEL_PID=""
HARNESS_PID=""

cleanup() {
  if [ -n "$HARNESS_PID" ] && kill -0 "$HARNESS_PID" 2>/dev/null; then
    kill "$HARNESS_PID" 2>/dev/null || true
    wait "$HARNESS_PID" 2>/dev/null || true
  fi
  if [ -n "$UMBRIEL_PID" ] && kill -0 "$UMBRIEL_PID" 2>/dev/null; then
    kill "$UMBRIEL_PID" 2>/dev/null || true
    wait "$UMBRIEL_PID" 2>/dev/null || true
  fi
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

export XDG_RUNTIME_DIR XDG_CONFIG_HOME

dbus-run-session -- bash -c '
  set -euo pipefail
  WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=1 umbriel -c "'"$UMBRIEL_CFG"'" >"'"$TMP_DIR"'/umbriel.log" 2>&1 &
  UMBRIEL_PID=$!
  echo "$UMBRIEL_PID" > "'"$TMP_DIR"'/umbriel.pid"

  for _ in $(seq 1 50); do
    if ls "'"$XDG_RUNTIME_DIR"'"/wayland-* >/dev/null 2>&1; then
      break
    fi
    sleep 0.1
  done

  export WAYLAND_DISPLAY
  WAYLAND_DISPLAY="$(basename "$(ls -1 "'"$XDG_RUNTIME_DIR"'"/wayland-* | head -n 1)")"
  if ls "'"$XDG_RUNTIME_DIR"'"/umbriel-*.sock >/dev/null 2>&1; then
    export UMBRIEL_SOCKET
    UMBRIEL_SOCKET="$(ls -1 "'"$XDG_RUNTIME_DIR"'"/umbriel-*.sock | head -n 1)"
  fi

  umbriel output-create ARRANGE-2 2560x1080@60 >/dev/null

  qs -p tests/display_arrangement_harness.qml >"'"$TMP_DIR"'/qs.log" 2>&1 &
  HARNESS_PID=$!
  echo "$HARNESS_PID" > "'"$TMP_DIR"'/qs.pid"

  for _ in $(seq 1 50); do
    if qs ipc --pid "$HARNESS_PID" call arrangementTest state 2>/dev/null | grep -q "\"available\":true"; then
      break
    fi
    sleep 0.1
  done

  # 1. Preview move and revert
  qs ipc --pid "$HARNESS_PID" call arrangementTest preview ARRANGE-2 0 1080 >/dev/null
  sleep 1
  qs ipc --pid "$HARNESS_PID" call arrangementTest revert >/dev/null
  sleep 1

  # 2. Second apply with keep
  qs ipc --pid "$HARNESS_PID" call arrangementTest preview ARRANGE-2 0 1080 >/dev/null
  sleep 1
  qs ipc --pid "$HARNESS_PID" call arrangementTest keep >/dev/null
  sleep 0.5

  umbriel outputs --json | python3 -c "
import sys, json
outs = json.load(sys.stdin)
by_name = {o[\"name\"]: o for o in outs}
assert by_name[\"ARRANGE-2\"][\"position\"] == {\"x\": 0, \"y\": 1080}, by_name
"
  echo "DISPLAY_ARRANGEMENT_OK"
'
