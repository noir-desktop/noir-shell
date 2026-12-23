#!/usr/bin/env bash
# Tests for scripts/mem-profile.sh (and scripts/mem-compare.sh).
# Usage: bash tests/mem_profile_test.sh
# Output: one ok/FAIL line per case. Exits 0 when all pass.
set -eo pipefail

cd "$(dirname "$0")/.."

pass=0
fail=0

ok() {
  pass=$((pass + 1))
  echo "ok: $1"
}

bad() {
  fail=$((fail + 1))
  echo "FAIL: $1"
}

# Case 1: fixture proc tree prints the exact line.
out=$(bash scripts/mem-profile.sh --proc-root "$PWD/tests/fixtures/proc" --pid 4242 --label fixture)
if [ "$out" = "fixture rss_mb=867 anon_pss_mb=722 gpu_resident_mb=468 threads=3" ]; then
  ok "fixture line"
else
  bad "fixture line (got: $out)"
fi

# Case 2: missing pid exits 2 with the sentinel message.
set +e
out=$(bash scripts/mem-profile.sh --proc-root "$PWD/tests/fixtures/proc" --pid 999999 2>&1)
code=$?
set -e
if [ "$code" = "2" ] && [ "$out" = "mem-profile: no such process" ]; then
  ok "missing process"
else
  bad "missing process (code=$code got: $out)"
fi

# Case 3: MainPID of 0 exits 2.
tmp=$(mktemp -d)
printf '#!/usr/bin/env bash\necho 0\n' > "$tmp/fake-systemctl"
chmod +x "$tmp/fake-systemctl"
set +e
out=$(SYSTEMCTL="$tmp/fake-systemctl" bash scripts/mem-profile.sh --proc-root "$PWD/tests/fixtures/proc" 2>&1)
code=$?
set -e
if [ "$code" = "2" ] && [ "$out" = "mem-profile: no such process" ]; then
  ok "zero MainPID"
else
  bad "zero MainPID (code=$code got: $out)"
fi
rm -rf "$tmp"

# Case 4: fdinfo value in MiB is converted to KiB before summing.
tmp=$(mktemp -d)
mkdir -p "$tmp/5150/task/1" "$tmp/5150/fdinfo"
printf 'Rss:              1048576 kB\nPss_Anon:          524288 kB\n' > "$tmp/5150/smaps_rollup"
printf 'pos:\t0\ndrm-client-id:\t7\ndrm-resident-system0:\t100 MiB\n' > "$tmp/5150/fdinfo/9"
out=$(bash scripts/mem-profile.sh --proc-root "$tmp" --pid 5150 --label mib)
rm -rf "$tmp"
if [ "$out" = "mib rss_mb=1024 anon_pss_mb=512 gpu_resident_mb=100 threads=1" ]; then
  ok "MiB conversion"
else
  bad "MiB conversion (got: $out)"
fi

# Case 5: dry-run prints the set-environment command without running anything.
count=$(bash scripts/mem-compare.sh --dry-run --runs 1 baseline vulkan:QSG_RHI_BACKEND=vulkan | grep -c "^+ .* set-environment QSG_RHI_BACKEND=vulkan")
if [ "$count" = "1" ]; then
  ok "dry-run set-environment"
else
  bad "dry-run set-environment (count=$count)"
fi

# Case 6: real run with a fake SYSTEMCTL sees set, restart, unset in order.
tmp=$(mktemp -d)
printf '#!/usr/bin/env bash\nlog="$0.log"\nif [ "$1" = "--user" ] && [ "$2" = "show" ]; then\n  echo "%s"\nelse\n  echo "$*" >> "$log"\nfi\n' "$$" > "$tmp/fake-systemctl"
chmod +x "$tmp/fake-systemctl"
SYSTEMCTL="$tmp/fake-systemctl" bash scripts/mem-compare.sh --runs 1 --wait 0 baseline foo:FOO_BAR=1 > "$tmp/table.txt"
order=$(grep -E "set-environment|restart|unset-environment" "$tmp/fake-systemctl.log" | tr '\n' ';')
if [ "$order" = "--user restart noir-shell.service;--user set-environment FOO_BAR=1;--user restart noir-shell.service;--user unset-environment FOO_BAR;--user restart noir-shell.service;" ]; then
  ok "systemctl order"
else
  bad "systemctl order (got: $order)"
fi
rows=$(grep -c "^| \(baseline\|foo\) " "$tmp/table.txt")
medians=$(grep -c "| median |" "$tmp/table.txt")
if [ "$rows" = "4" ] && [ "$medians" = "2" ]; then
  ok "table rows and medians"
else
  bad "table rows and medians (rows=$rows medians=$medians)"
fi
rm -rf "$tmp"

# Case 7: an interrupt mid-run still unsets the variables and restarts the unit.
tmp=$(mktemp -d)
printf '#!/usr/bin/env bash\necho "$*" >> "$0.log"\n' > "$tmp/fake-systemctl"
chmod +x "$tmp/fake-systemctl"
set +e
SYSTEMCTL="$tmp/fake-systemctl" bash scripts/mem-compare.sh --runs 1 --wait 30 foo:FOO_BAR=1 > /dev/null 2>&1 &
bg=$!
sleep 1
kill -TERM $bg 2>/dev/null
wait $bg
set -e
restarts=$(grep -c "restart noir-shell.service" "$tmp/fake-systemctl.log" || true)
if grep -q "unset-environment FOO_BAR" "$tmp/fake-systemctl.log" && [ "$restarts" -ge 2 ]; then
  ok "interrupt trap"
else
  bad "interrupt trap (restarts=$restarts)"
fi
rm -rf "$tmp"

# Case 9: mem-compare waits until two consecutive RSS samples are within 2%.
tmp=$(mktemp -d)
printf '#!/usr/bin/env bash\nexit 0\n' > "$tmp/fake-systemctl"
printf '#!/usr/bin/env bash\nf="%s/count"\nn=$(cat "$f" 2>/dev/null || echo 0)\nn=$((n + 1))\necho "$n" > "$f"\nset -- 400 700 780 805 806 900\neval "v=\\${$n}"\necho "fake rss_mb=$v anon_pss_mb=1 gpu_resident_mb=2 threads=3"\n' "$tmp" > "$tmp/fake-profile"
chmod +x "$tmp/fake-systemctl" "$tmp/fake-profile"
out=$(SYSTEMCTL="$tmp/fake-systemctl" MEM_PROFILE_CMD="bash $tmp/fake-profile" bash scripts/mem-compare.sh --runs 1 --wait 0 --interval 0 --max-wait 20 baseline)
if grep -q '^| baseline | 1 | 806 |' <<<"$out" && [ "$(cat "$tmp/count")" = "5" ]; then
  ok "settle wait stops at two samples within 2%"
else
  bad "settle wait (count=$(cat "$tmp/count" 2>/dev/null) got: $out)"
fi
rm -rf "$tmp"

echo "pass=$pass fail=$fail"
[ "$fail" -eq 0 ]
