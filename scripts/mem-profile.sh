#!/usr/bin/env bash
# Print one memory line for a process.
#
# Usage: scripts/mem-profile.sh [--pid <pid>] [--label <label>] [--proc-root <dir>]
# Output: <label> rss_mb=<int> anon_pss_mb=<int> gpu_resident_mb=<int> threads=<int>
# Exits 2 with "mem-profile: no such process" when the pid cannot be profiled.
set -eo pipefail

cd "$(dirname "$0")/.."

PID=""
LABEL="noir-shell"
PROC_ROOT="/proc"

while [ $# -gt 0 ]; do
  case "$1" in
    --pid) PID="$2"; shift 2 ;;
    --label) LABEL="$2"; shift 2 ;;
    --proc-root) PROC_ROOT="$2"; shift 2 ;;
    *) echo "mem-profile: unknown flag $1" >&2; exit 2 ;;
  esac
done

if [ -z "$PID" ]; then
  PID="$(${SYSTEMCTL:-systemctl} --user show noir-shell.service -p MainPID --value 2>/dev/null || true)"
fi

if [ -z "$PID" ] || [ "$PID" = "0" ] || [ ! -d "$PROC_ROOT/$PID" ]; then
  echo "mem-profile: no such process"
  exit 2
fi

ROLLUP="$PROC_ROOT/$PID/smaps_rollup"
if [ ! -f "$ROLLUP" ]; then
  echo "mem-profile: no such process"
  exit 2
fi

rss_kb=$(awk '/^Rss:/ { print $2; exit }' "$ROLLUP")
anon_kb=$(awk '/^Pss_Anon:/ { print $2; exit }' "$ROLLUP")
if [ -z "$anon_kb" ]; then
  anon_kb=$(awk '/^Pss:/ { print $2; exit }' "$ROLLUP")
fi
rss_kb=${rss_kb:-0}
anon_kb=${anon_kb:-0}

threads=0
if [ -d "$PROC_ROOT/$PID/task" ]; then
  threads=$(ls "$PROC_ROOT/$PID/task" | wc -l)
  threads=$(echo "$threads" | tr -d ' ')
fi

# Sum drm-resident-system0 once per drm-client-id. Values may be in
# KiB (used as-is) or MiB (converted to KiB).
gpu_kb=0
if [ -d "$PROC_ROOT/$PID/fdinfo" ]; then
  gpu_kb=$(awk '
    /drm-client-id:/ { id = $2 }
    /drm-resident-system0:/ {
      val = $2; unit = $3;
      kb = val;
      if (unit == "MiB") kb = val * 1024;
      if (!(id in seen)) { seen[id] = kb; total += kb; }
    }
    END { print total + 0 }
  ' "$PROC_ROOT/$PID/fdinfo/"* 2>/dev/null || echo 0)
fi

rss_mb=$((rss_kb / 1024))
anon_mb=$((anon_kb / 1024))
gpu_mb=$((gpu_kb / 1024))

echo "$LABEL rss_mb=$rss_mb anon_pss_mb=$anon_mb gpu_resident_mb=$gpu_mb threads=$threads"
