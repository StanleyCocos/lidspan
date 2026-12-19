#!/bin/bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "$0")/.." && pwd)"
build_dir="$repo_dir/build"
probe="$build_dir/LidSpanPowerProbe"
mkdir -p "$build_dir"

xcrun swiftc -module-cache-path "$build_dir/ModuleCache" -target arm64-apple-macos13.0 \
    "$repo_dir/Shared/PowerState.swift" "$repo_dir/Tools/LidSpanPowerProbe.swift" -o "$probe"

sudo -v
run_dir="$(mktemp -d "$build_dir/power-test.XXXXXXXX")"
printf 'Test records: %s\n' "$run_dir"
/usr/bin/pmset -g > "$run_dir/pmset-before.txt"
(
    until_epoch="$(($(/bin/date +%s) + 240))"
    while [ "$(/bin/date +%s)" -lt "$until_epoch" ]; do
        /bin/date '+%s %Y-%m-%d %H:%M:%S %z'
        /bin/sleep 1
    done
) > "$run_dir/heartbeat.txt" </dev/null &
echo "$!" > "$run_dir/heartbeat.pid"

status=0
sudo "$probe" | tee "$run_dir/probe.txt" || status=$?
/usr/bin/pmset -g > "$run_dir/pmset-after.txt"
exit "$status"
