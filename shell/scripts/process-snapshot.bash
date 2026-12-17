#!/usr/bin/env bash
# Snapshot process CPU ticks and RSS pages from /proc for noir-shell.
# Prints the /proc/uptime stamp on the first line, then one tab-separated
# row per process: PID, start ticks, CPU ticks (utime+stime), RSS pages, name.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: process-snapshot.bash [-h|--help]

Print the /proc/uptime stamp followed by tab-separated process rows
(PID, start ticks, CPU ticks, RSS pages, name) to stdout.
EOF
}

if [[ $# -gt 0 ]]; then
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'error: unknown argument: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
fi

if [[ ! -r /proc/uptime ]]; then
  printf 'error: cannot read /proc/uptime\n' >&2
  exit 1
fi

uptime_now=""
read -r uptime_now _ < /proc/uptime || {
  printf 'error: cannot read /proc/uptime\n' >&2
  exit 1
}
printf '%s\n' "$uptime_now"

for dir in /proc/[0-9]*; do
  pid="${dir#/proc/}"
  case "$pid" in
    ''|*[!0-9]*) continue ;;
  esac
  stat_file="$dir/stat"
  [[ -r "$stat_file" ]] || continue
  content=""
  if ! content=$(<"$stat_file"); then
    continue
  fi
  [[ "$content" == *"("*")"* ]] || continue
  inner="${content#*\(}"
  name="${inner%\)*}"
  after="${inner##*\)}"
  # Field 3 onwards: index 11 utime, 12 stime, 19 starttime, 21 rss.
  read -ra fields <<< "$after" || continue
  [[ ${#fields[@]} -ge 22 ]] || continue
  utime="${fields[11]}"
  stime="${fields[12]}"
  starttime="${fields[19]}"
  rss="${fields[21]}"
  if [[ ! "$utime" =~ ^[0-9]+$ || ! "$stime" =~ ^[0-9]+$ || ! "$starttime" =~ ^[0-9]+$ || ! "$rss" =~ ^[0-9]+$ ]]; then
    continue
  fi
  name="${name//$'\t'/ }"
  name="${name//$'\n'/ }"
  [[ -n "$name" ]] || continue
  cpu_ticks=$((utime + stime))
  printf '%s\t%s\t%s\t%s\t%s\n' "$pid" "$starttime" "$cpu_ticks" "$rss" "$name"
done
