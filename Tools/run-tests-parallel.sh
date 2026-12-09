#!/bin/bash
# run-tests-parallel.sh
# Guest House — accessible virtual machines
#
# The whole suite in about half the time (2026-11-01, the user's request): one
# group for each Linux distribution, side by side, then what can't be.
#   - The app's own identifier and signature run Windows, the update and what
#     the Mac has one of. Every other group is a clone with an identifier of its
#     own: two copies with one identifier lose their arguments, and loginwindow
#     stops the second (avm-own-copy.sh). A clone is signed for this Mac only.
#   - A second group can't use a machine's disk, so the Debian tests that need
#     the app's own signature (camera, microphone) or that a clone can't do
#     (Finder send) run last, one at a time, with two machines at once.
#   - With Guest House open, even the app's own groups run from a copy: quit Guest House first,
#     or the camera and microphone tests fail for want of its signature.
#   - A clone may not be able to look up .local names, so Remote Desktop's name is checked
#     only on the app's own identifier.
#
#   Tools/run-tests-parallel.sh --app PATH [--windows FOLDER] [--with-downloads] --out FOLDER
#
# A failure here still gets a rerun alone before it's believed: load can do it.
set -uo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP=""; OUT=""; PASS=()
while [ $# -gt 0 ]; do
    case "$1" in
        --app) APP="$2"; shift 2 ;;
        --out) OUT="$2"; shift 2 ;;
        --windows) PASS+=(--windows "$2"); shift 2 ;;
        --with-downloads) PASS+=(--with-downloads); shift ;;
        *) echo "Unknown option: $1"; exit 64 ;;
    esac
done
[ -n "$APP" ] && [ -n "$OUT" ] || { echo "Usage: $0 --app PATH --out FOLDER [--windows FOLDER] [--with-downloads]"; exit 64; }
mkdir -p "$OUT"
. "$REPO_ROOT/Tools/avm-own-copy.sh"
LAST="debian-camera debian-microphone debian-two debian-finder"
COPIES=()
# 2026-12-09 (the audit of 2026-11-05, #24): each group's exit status is
# kept, and a failed app copy is a failure. A group that never ran (no
# copy, no app, stopped part way) has no failed test in its log, so the
# count below read it as nothing wrong.
GROUP_PIDS=(); GROUP_NAMES=(); ENDED=(); BROKEN=0
"$REPO_ROOT/Tools/run-all-tests.sh" --app "$APP" ${PASS[@]+"${PASS[@]}"} --out "$OUT/main" \
    --only "unit accessibility monitors windows update tour screen-reader-downloads" > "$OUT/main.log" 2>&1 < /dev/null &
GROUP_PIDS+=($!); GROUP_NAMES+=(main)
group() {
    local name="$1"; shift
    if ! avm_own_copy "$APP" "par$name" always || [ ! -x "$AVM_COPY/Contents/MacOS/Guest House" ]; then
        [ -z "$AVM_COPY_DIR" ] || COPIES+=("$AVM_COPY_DIR")
        echo "Couldn't make a copy of Guest House for the $name group, so none of its tests ran." > "$OUT/$name.log"
        ENDED+=("$name:1")
        return
    fi
    COPIES+=("$AVM_COPY_DIR")
    "$REPO_ROOT/Tools/run-all-tests.sh" --app "$AVM_COPY" ${PASS[@]+"${PASS[@]}"} --out "$OUT/$name" "$@" > "$OUT/$name.log" 2>&1 < /dev/null &
    GROUP_PIDS+=($!); GROUP_NAMES+=("$name")
}
group debian --only debian --skip "$LAST"
for distro in ubuntu fedora kali almalinux rocky opensuse; do group "$distro" --only "$distro"; done
i=0
for pid in "${GROUP_PIDS[@]}"; do
    wait "$pid"; ENDED+=("${GROUP_NAMES[$i]}:$?")
    i=$((i + 1))
done
"$REPO_ROOT/Tools/run-all-tests.sh" --app "$APP" ${PASS[@]+"${PASS[@]}"} --out "$OUT/last" --only "$LAST" > "$OUT/last.log" 2>&1 < /dev/null
ENDED+=("last:$?")
for copy in ${COPIES[@]+"${COPIES[@]}"}; do rm -rf "$copy"; done
echo
FAILED=0; PASSED=0
for log in "$OUT"/*.log; do
    grep -E "^   (FAILED|TIMED OUT|NO VERDICT|SKIPPED)|not checked" "$log" | cut -c1-160
    p="$(grep -c '… PASSED' "$log")"; f="$(grep -cE '… (FAILED|TIMED OUT|NO VERDICT)' "$log")"
    PASSED=$((PASSED + p)); FAILED=$((FAILED + f))
done
# A group that ended badly without getting as far as its report: its tests
# did not run. (One that reported, with nothing but skips, is as before.)
for ended in "${ENDED[@]}"; do
    name="${ended%%:*}"; status="${ended##*:}"
    [ "$status" != 0 ] || continue
    grep -qE '^[0-9]+ passed, [0-9]+ failed, ' "$OUT/$name.log" 2>/dev/null && continue
    BROKEN=$((BROKEN + 1))
    echo "   FAILED     the $name group did not run to its report (exit status $status): $(tail -1 "$OUT/$name.log" 2>/dev/null | cut -c1-120)"
done
if [ "$BROKEN" = 0 ]; then
    echo "$PASSED passed, $FAILED failed. Outputs: $OUT"
else
    echo "$PASSED passed, $FAILED failed, and $BROKEN groups did not run. Outputs: $OUT"
    echo "Next: read the log of each group named above in $OUT, then run this again."
fi
[ "$FAILED" = 0 ] && [ "$BROKEN" = 0 ] && [ "$PASSED" -gt 0 ]
