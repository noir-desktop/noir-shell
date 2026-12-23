#!/usr/bin/env bash
# Guards the noir-ui rule: no hand-drawn control may shadow a shared
# primitive. Counts raw control usages per .qml file, minus the layout-proprio
# exceptions listed in check-consumers.allow, and fails when any remains.
#
# Usage: scripts/check-consumers.sh
# Output: one "<file>: <N> usos [(reason)]" line per .qml file, then
# "total: <N>". Exits 1 when the total passes ALLOWANCE (0).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

ALLOW="$ROOT/scripts/check-consumers.allow"
ALLOWANCE=0

PATTERNS=(
  'Controls.TextField {'
  'Controls.Button {'
  'Controls.AbstractButton {'
  'TextInput {'
  'TextField {'
  'PanelPill'
)

mapfile -t ALLOW_FIELDS < <(sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$ALLOW" | cut -d: -f1)

total=0
rg_args=()
for pattern in "${PATTERNS[@]}"; do
  rg_args+=(-e "$pattern")
done
while IFS= read -r file; do
  findings=$(rg -n -F "${rg_args[@]}" -- "$file" || true)
  # Ui.TextField and Ui.PanelPill are the shared primitives, not raw copies.
  findings=$(printf '%s\n' "$findings" | grep -v 'Ui\.TextField {\|Ui\.PanelPill' || true)
  [ -z "$findings" ] && { echo "$file: 0 usos"; continue; }
  rest=0
  reasons=()
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    allowed=""
    for field in "${ALLOW_FIELDS[@]}"; do
      if [[ "$file" == *"$field"* ]]; then
        allowed="$field"
        break
      fi
    done
    if [ -z "$allowed" ]; then
      rest=$((rest + 1))
    else
      reason=$(grep -F "$allowed" "$ALLOW" | head -1 | cut -d: -f2- | sed 's/^ *//')
      reasons+=("$reason")
    fi
  done <<< "$findings"
  if [ "${#reasons[@]}" -gt 0 ]; then
    uniq_reasons=$(printf '%s\n' "${reasons[@]}" | sort -u | paste -sd'; ' -)
    echo "$file: $rest usos ($uniq_reasons)"
  else
    echo "$file: $rest usos"
  fi
  total=$((total + rest))
done < <(find shell -name '*.qml' | sort)

echo "total: $total"
[ "$total" -gt "$ALLOWANCE" ] && exit 1
exit 0
