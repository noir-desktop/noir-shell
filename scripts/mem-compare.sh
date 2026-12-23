#!/usr/bin/env bash
# Compare shell memory across Qt render backend variants.
#
# Usage: scripts/mem-compare.sh [--runs <n>] [--wait <seconds>] [--interval <s>]
#        [--max-wait <s>] [--dry-run]
#        <baseline | name:VAR=VAL[,VAR=VAL] ...>
# After the minimum --wait (default 240 s: Vulkan stalls for minutes mid-start
# and a short wait settles on that stall), it samples every --interval seconds until two
# consecutive RSS readings are within 2%, or --max-wait seconds pass, and
# reports the last sample. A fixed wait measured Vulkan before it finished
# starting (it takes minutes), so settling is the rule.
# Output: a Markdown table with one row per run plus a median row per variant.
# With --dry-run, prints every command it would run prefixed with "+ " and
# runs none of them. A trap unsets every variable it set and restarts the
# unit once when the script exits early.
set -eo pipefail

cd "$(dirname "$0")/.."

SYS="${SYSTEMCTL:-systemctl}"
RUNS=3
WAIT=240
INTERVAL=15
MAX_WAIT=300
PROFILE="${MEM_PROFILE_CMD:-bash scripts/mem-profile.sh}"
DRY=0
VARIANTS=""

while [ $# -gt 0 ]; do
  case "$1" in
    --runs) RUNS="$2"; shift 2 ;;
    --wait) WAIT="$2"; shift 2 ;;
    --interval) INTERVAL="$2"; shift 2 ;;
    --max-wait) MAX_WAIT="$2"; shift 2 ;;
    --dry-run) DRY=1; shift ;;
    -h|--help)
      echo "Usage: scripts/mem-compare.sh [--runs <n>] [--wait <s>] [--interval <s>] [--max-wait <s>] [--dry-run] <variant ...>"
      exit 0 ;;
    --*) echo "mem-compare: unknown flag $1" >&2; exit 2 ;;
    *) VARIANTS="$VARIANTS $1"; shift ;;
  esac
done

if [ -z "$VARIANTS" ]; then
  echo "mem-compare: give at least one variant" >&2
  exit 2
fi

ALL_VARS=""
DONE=0

run() {
  if [ "$DRY" = "1" ]; then
    echo "+ $*"
  else
    "$@"
  fi
}

cleanup() {
  if [ "$DONE" = "1" ]; then
    return
  fi
  if [ -n "$ALL_VARS" ]; then
    # shellcheck disable=SC2086
    run $SYS --user unset-environment $ALL_VARS
  fi
  run $SYS --user restart noir-shell.service
}

trap cleanup EXIT
trap 'exit 130' INT TERM

median_of() {
  printf '%s\n' $1 | sort -n | awk 'NR==n { print $1 }' n=$((($2 + 1) / 2))
}

echo "| variant | run | rss_mb | anon_pss_mb | gpu_resident_mb | threads |"

# shellcheck disable=SC2086
for spec in $VARIANTS; do
  case "$spec" in
    baseline) name="baseline"; assigns="" ;;
    *:*)
      name="${spec%%:*}"
      assigns="${spec#*:}" ;;
    *) echo "mem-compare: bad variant $spec (want baseline or name:VAR=VAL)" >&2; exit 2 ;;
  esac

  set_args=""
  unset_args=""
  if [ -n "$assigns" ]; then
    old_ifs="$IFS"
    IFS=","
    # shellcheck disable=SC2086
    for a in $assigns; do
      set_args="$set_args $a"
      var="${a%%=*}"
      unset_args="$unset_args $var"
      case " $ALL_VARS " in
        *" $var "*) ;;
        *) ALL_VARS="$ALL_VARS $var" ;;
      esac
    done
    IFS="$old_ifs"
  fi

  if [ -n "$set_args" ]; then
    # shellcheck disable=SC2086
    run $SYS --user set-environment $set_args
  fi

  rss_list=""; anon_list=""; gpu_list=""; thr_list=""
  i=1
  while [ "$i" -le "$RUNS" ]; do
    run $SYS --user restart noir-shell.service
    if [ "$DRY" = "1" ]; then
      echo "+ sleep $WAIT"
      echo "+ $PROFILE --label $name-run$i (settled)"
      rss="0"; anon="0"; gpu="0"; thr="0"
    else
      sleep "$WAIT"
      line=$($PROFILE --label "$name-run$i")
      prev=$(echo "$line" | sed -n 's/.* rss_mb=\([0-9]*\).*/\1/p')
      if [ "$INTERVAL" -gt 0 ]; then
        max_samples=$((MAX_WAIT / INTERVAL))
      else
        max_samples=20
      fi
      n=1
      while [ "$n" -lt "$max_samples" ]; do
        sleep "$INTERVAL"
        line=$($PROFILE --label "$name-run$i")
        cur=$(echo "$line" | sed -n 's/.* rss_mb=\([0-9]*\).*/\1/p')
        diff=$((cur > prev ? cur - prev : prev - cur))
        if [ $((diff * 50)) -le "$cur" ]; then
          break
        fi
        prev="$cur"
        n=$((n + 1))
      done
      rss=$(echo "$line" | sed -n 's/.* rss_mb=\([0-9]*\).*/\1/p')
      anon=$(echo "$line" | sed -n 's/.* anon_pss_mb=\([0-9]*\).*/\1/p')
      gpu=$(echo "$line" | sed -n 's/.* gpu_resident_mb=\([0-9]*\).*/\1/p')
      thr=$(echo "$line" | sed -n 's/.* threads=\([0-9]*\).*/\1/p')
      echo "| $name | $i | $rss | $anon | $gpu | $thr |"
    fi
    rss_list="$rss_list $rss"; anon_list="$anon_list $anon"
    gpu_list="$gpu_list $gpu"; thr_list="$thr_list $thr"
    i=$((i + 1))
  done

  if [ -n "$unset_args" ]; then
    # shellcheck disable=SC2086
    run $SYS --user unset-environment $unset_args
  fi

  if [ "$DRY" != "1" ]; then
    # shellcheck disable=SC2086
    echo "| $name | median | $(median_of "$rss_list" "$RUNS") | $(median_of "$anon_list" "$RUNS") | $(median_of "$gpu_list" "$RUNS") | $(median_of "$thr_list" "$RUNS") |"
  fi
done

run $SYS --user restart noir-shell.service
DONE=1
trap - EXIT
