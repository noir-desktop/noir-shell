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

echo "pass=$pass fail=$fail"
[ "$fail" -eq 0 ]
