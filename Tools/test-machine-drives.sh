#!/bin/bash
# test-machine-drives.sh
# Guest House — accessible virtual machines
#
# The second drive and a grown disk on real machines (2026-11-03). That test
# changes the disk, so it's apart from run-all-tests.sh and runs on throwaway
# clones of the newest Windows and Debian test machines, side by side.
#
#   Tools/test-machine-drives.sh [--app PATH] OUT_FOLDER

set -uo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$REPO_ROOT/Tools/avm-own-copy.sh"
C="$HOME/Library/Caches/AVM-build"
APP="$C/DerivedData/Build/Products/Debug/Guest House.app"
if [ "${1:-}" = "--app" ]; then APP="$2"; shift 2; fi
OUT="${1:?Usage: $0 [--app PATH] OUT_FOLDER}"
mkdir -p "$OUT"

# 2026-12-09, tenth audit #6.13: the newest machine by the date in its name,
# as Tools/run-all-tests.sh picks it and for its reason (it was by
# modification time here), and never one an install test is still working
# in or left after failing (.avm-install-unfinished).
newest() {
    local d
    # shellcheck disable=SC2231
    for d in "$C"/$1-*; do
        [ -d "$d" ] || continue
        [ ! -e "$d/.avm-install-unfinished" ] || continue
        echo "$d"
    done | sort | tail -1
}

run() {
    local guest="$1" machine work copy dir
    machine="$(newest "$2")"
    [ -n "$machine" ] || { echo "FAILED: no $2 machine in $C." > "$OUT/$guest.txt"; return; }
    # Not cloned while it runs (tenth audit #6.13): the clone of a disk
    # that is being written can't be trusted.
    if pgrep -f "qemu-system.*$machine" >/dev/null 2>&1; then
        echo "FAILED: $(basename "$machine") is running, so it was not cloned." > "$OUT/$guest.txt"
        return
    fi
    work="$C/dt-$guest"
    rm -rf "$work"
    cp -c -R "$machine" "$work" || { echo "FAILED: could not clone $(basename "$machine")." > "$OUT/$guest.txt"; rm -rf "$work"; return; }
    rm -f "$work"/*.sock
    avm_own_copy "$APP" "dt$guest" always || { echo "FAILED: could not make a copy of Guest House for the test." > "$OUT/$guest.txt"; rm -rf "$work"; return; }
    copy="$AVM_COPY"; dir="$AVM_COPY_DIR"
    "$copy/Contents/MacOS/Guest House" --test-machine-drives --vm "$work" --guest "$guest" > "$OUT/$guest.txt" 2>&1
    echo "exit $?" >> "$OUT/$guest.txt"
    cp "$work/qemu.log" "$OUT/$guest-qemu.log" 2>/dev/null
    [ -n "$dir" ] && rm -rf "$dir"
    rm -rf "$work"
}

# An earlier run's verdict isn't this one's.
rm -f "$OUT/windows.txt" "$OUT/debian.txt"
run windows install-test &
run debian debian-test &
wait

# 2026-12-09, tenth audit #6.13: a verdict and an exit status. It printed
# "finished" and exited 0 whatever happened, with each job's result only
# in its text file.
failed=0
for guest in windows debian; do
    if grep -q '^PASSED' "$OUT/$guest.txt" 2>/dev/null && ! grep -q '^FAILED' "$OUT/$guest.txt" && grep -q '^exit 0$' "$OUT/$guest.txt"; then
        echo "$guest: PASSED"
    else
        failed=$((failed + 1))
        echo "$guest: FAILED. $(grep -m1 -E '^(FAILED|exit [0-9]+)' "$OUT/$guest.txt" 2>/dev/null || echo "It wrote no verdict.")"
    fi
done
if [ "$failed" = 0 ]; then
    echo "PASSED: the drive tests passed on both machines. Outputs: $OUT"
else
    echo "FAILED: $failed of the 2 drive tests did not pass."
    echo "Next: read $OUT/windows.txt and $OUT/debian.txt, and the QEMU logs beside them."
    exit 1
fi
