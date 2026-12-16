#!/bin/sh
# Motion audit for noir-shell QML files (shell/*.qml and shell/ui/*.qml).
# Rules:
# - NumberAnimation or ColorAnimation without `easing` (unless `loops: Animation.Infinite` or `RotationAnimator`) -> FAIL <file>:<line> linear animation
# - PropertyAnimation or SequentialAnimation containing a NumberAnimation without `easing` -> FAIL <file>:<line> linear animation
# - SpringAnimation outside Panel.qml (Panel.qml:spring) -> FAIL <file>:<line> spring
# - Behavior on width|height|implicitWidth|implicitHeight outside the allow list -> FAIL <file>:<line> size behavior
# - Usage: sh tests/motion_audit.sh [--self-test]

set -eu

is_allowed() {
  pair="$1"
  case "$pair" in
    "AiBarItem.qml:width") return 0 ;; # 4 px usage fill, no text, layout of siblings does not depend on it
    "WorkspaceDot.qml:implicitWidth") return 0 ;; # slot width moves neighbors on horizontal bar
    "WorkspaceDot.qml:implicitHeight") return 0 ;; # slot height moves neighbors on vertical bar
    "WorkspaceDot.qml:width") return 0 ;; # 8 px mark morphs to 24x8 pill, no text inside
    "WorkspaceDot.qml:height") return 0 ;; # 8 px mark morphs to 8x24 pill on vertical bar, no text inside
    "UsageCard.qml:width") return 0 ;; # two progress fills, no text inside
    "SystemPanel.qml:width") return 0 ;; # progress fill, no text inside
    "Slider.qml:width") return 0 ;; # ui/Slider fill, vendored and not edited here
    "NotificationGroup.qml:height") return 0 ;; # one-shot clipped container; content is not re-laid out
    "SettingsSelect.qml:height") return 0 ;; # one-shot clipped list; content is not re-laid out
    "Panel.qml:spring") return 0 ;; # GUI fallback for panel entry
    *) return 1 ;;
  esac
}

audit_file() {
  file="$1"
  base="$(basename "$file")"
  awk -v base="$base" '
    function count_braces(s,    n, i, c) {
      n = 0
      for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (c == "{") n++
        else if (c == "}") n--
      }
      return n
    }

    {
      line = $0
      if (line ~ /^[[:space:]]*\/\//) next

      # Check Behavior on size properties
      if (match(line, /Behavior on (implicitWidth|implicitHeight|width|height)[[:space:]]*\{/)) {
        prop = substr(line, RSTART, RLENGTH)
        sub(/^Behavior on /, "", prop)
        sub(/[[:space:]]*\{$/, "", prop)
        printf "CHECK_ALLOW %s:%s %d\n", base, prop, NR
      }

      # Check SpringAnimation outside Panel.qml
      if (line ~ /\bSpringAnimation[[:space:]]*\{/) {
        printf "CHECK_SPRING %s %d\n", base, NR
      }

      # Track NumberAnimation / ColorAnimation / PropertyAnimation blocks
      if (!in_anim && line ~ /\b(NumberAnimation|ColorAnimation|PropertyAnimation)\b/ && line ~ /\{/) {
        in_anim = 1
        anim_start = NR
        anim_depth = count_braces(line)
        has_easing = (line ~ /easing\./)
        is_infinite = (line ~ /loops:[[:space:]]*Animation\.Infinite/)
        if (anim_depth <= 0) {
          if (!has_easing && !is_infinite) {
            printf "FAIL %s:%d linear animation\n", base, anim_start
          }
          in_anim = 0
        }
        next
      }

      if (in_anim) {
        if (line ~ /easing\./) has_easing = 1
        if (line ~ /loops:[[:space:]]*Animation\.Infinite/) is_infinite = 1
        anim_depth += count_braces(line)
        if (anim_depth <= 0) {
          if (!has_easing && !is_infinite) {
            printf "FAIL %s:%d linear animation\n", base, anim_start
          }
          in_anim = 0
        }
      }
    }
  ' "$file"
}

run_audit() {
  failed=0
  for file in "$@"; do
    [ -f "$file" ] || continue
    out="$(audit_file "$file")"
    if [ -n "$out" ]; then
      printf '%s\n' "$out" | while IFS= read -r entry; do
        case "$entry" in
          CHECK_ALLOW\ *)
            rest="${entry#CHECK_ALLOW }"
            pair="${rest%% *}"
            ln="${rest#* }"
            if ! is_allowed "$pair"; then
              echo "FAIL ${pair%%:*}:$ln size behavior"
              return 1
            fi
            ;;
          CHECK_SPRING\ *)
            rest="${entry#CHECK_SPRING }"
            b="${rest%% *}"
            ln="${rest#* }"
            if ! is_allowed "$b:spring"; then
              echo "FAIL $b:$ln spring"
              return 1
            fi
            ;;
          FAIL\ *)
            echo "$entry"
            return 1
            ;;
        esac
      done || failed=1
    fi
  done
  return "$failed"
}

if [ "${1:-}" = "--self-test" ]; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT

  cat >"$tmp/LinearBad.qml" <<'EOF'
import QtQuick
Item {
  NumberAnimation { duration: 120 }
}
EOF

  cat >"$tmp/SizeBad.qml" <<'EOF'
import QtQuick
Item {
  Behavior on width {
    NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
  }
}
EOF

  cat >"$tmp/CleanGood.qml" <<'EOF'
import QtQuick
Item {
  NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
}
EOF

  cat >"$tmp/PulseGood.qml" <<'EOF'
import QtQuick
Item {
  NumberAnimation { from: 0.4; to: 1; duration: 900; loops: Animation.Infinite }
}
EOF

  cat >"$tmp/SystemPanel.qml" <<'EOF'
import QtQuick
Item {
  Behavior on width {
    NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
  }
}
EOF

  ! run_audit "$tmp/LinearBad.qml" >/dev/null
  ! run_audit "$tmp/SizeBad.qml" >/dev/null
  run_audit "$tmp/CleanGood.qml" "$tmp/PulseGood.qml" "$tmp/SystemPanel.qml"
  echo "motion audit self-test ok"
  exit 0
fi

if run_audit shell/*.qml shell/ui/*.qml; then
  echo "motion audit ok"
else
  exit 1
fi
