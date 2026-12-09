#!/bin/bash
# run-all-tests.sh
# Guest House — accessible virtual machines
#
# Runs every automatic test Guest House has, one after another, and prints one
# report (2026-10-28). It builds nothing: it uses a Guest House build that already
# exists, and the test machines that Tools/test-windows-install.sh and
# Tools/test-linux-install.sh --keep leave in ~/Library/Caches/AVM-build.
# Nothing of yours is opened: the test jobs run machines from those
# folders only.
#
#   Tools/run-all-tests.sh [options]
#
#   --app PATH         the Guest House.app to test (default: the Debug build)
#   --windows FOLDER   a Windows test machine (default: the newest install-test-*)
#   --debian FOLDER    a Debian test machine (default: the newest debian-test-*)
#   --debian2 FOLDER   a second one, for two machines at once (default: the next newest)
#   --fedora FOLDER    a Fedora test machine (default: the newest fedora-test-*)
#   --ubuntu, --kali, --almalinux, --rocky, --opensuse FOLDER
#                      one of those (default: the newest ubuntu-test-* and so on)
#   --nvme             the Fedora machine is on NVMe (installed before 2026-10-27)
#   --only WORDS       run only the tests whose names contain one of the words
#                      (a hyphen stands for a space: debian-send)
#   --skip WORDS       skip the tests whose names contain one of the words
#   --with-downloads   include the screen-reader download test (NVDA, about 70 MB)
#   --out FOLDER       keep every test's output there (default: a temporary folder)
#   --list             print the tests that would run, and stop
#
# Every Linux Guest House installs gets the same core tests (2026-10-31); Debian
# also gets the rest. A distro with no test machine is skipped: make one
# with Tools/test-linux-install.sh --guest NAME --keep.
# The whole run takes about 90 minutes. Each test gets at most 25 minutes.
# One Guest House runs at a time: two launched
# together have lost their arguments before (2026-10-28). The report says
# PASSED, FAILED (with the checks that said NO), or NO VERDICT (the test
# ended without saying), and the script exits 1 when anything failed.

set -uo pipefail

CACHE="$HOME/Library/Caches/AVM-build"
APP="$CACHE/DerivedData/Build/Products/Debug/Guest House.app"
WINDOWS=""; DEBIAN=""; DEBIAN2=""; FEDORA=""; NVME=""
UBUNTU=""; KALI=""; ALMALINUX=""; ROCKY=""; OPENSUSE=""
ONLY=""; SKIP=""; DOWNLOADS=0; OUT=""; LIST=0
LIMIT=1500
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

while [ $# -gt 0 ]; do
    case "$1" in
        --app) APP="$2"; shift 2 ;;
        --windows) WINDOWS="$2"; shift 2 ;;
        --debian) DEBIAN="$2"; shift 2 ;;
        --debian2) DEBIAN2="$2"; shift 2 ;;
        --fedora) FEDORA="$2"; shift 2 ;;
        --ubuntu) UBUNTU="$2"; shift 2 ;;
        --kali) KALI="$2"; shift 2 ;;
        --almalinux) ALMALINUX="$2"; shift 2 ;;
        --rocky) ROCKY="$2"; shift 2 ;;
        --opensuse) OPENSUSE="$2"; shift 2 ;;
        --nvme) NVME=" --nvme"; shift ;;
        --only) ONLY="$2"; shift 2 ;;
        --skip) SKIP="$2"; shift 2 ;;
        --with-downloads) DOWNLOADS=1; shift ;;
        --out) OUT="$2"; shift 2 ;;
        --list) LIST=1; shift ;;
        -h|--help) sed -n "2,/^$/p" "$0"; exit 0 ;;
        *) echo "Unknown option $1. Run with --help."; exit 64 ;;
    esac
done

# By the date in the name, not the folder's modification time: the newest
# install has every feature the tests expect (an older Debian lacks the
# shared folder's sign-in script, 2026-10-28).
# Not a folder an install test is still working in, or one it left after
# failing (2026-12-09, tenth audit #6.16; the audit of 2026-11-05, #29):
# both have the newest name. The install tests keep a file named
# .avm-install-unfinished in the folder until the install has passed.
test_machines() {
    local d
    # shellcheck disable=SC2231
    for d in "$CACHE"/$1; do
        [ -d "$d" ] || continue
        [ ! -e "$d/.avm-install-unfinished" ] || continue
        echo "$d"
    done | sort
}
newest() { test_machines "$1" | tail -1; }
# None when there's only one (2026-10-31): the newest again ran "two
# machines" on one machine twice, which can't start.
second_newest() { local all; all="$(test_machines "$1")"; [ "$(echo "$all" | grep -c .)" -ge 2 ] && echo "$all" | tail -2 | head -1; }
[ -n "$WINDOWS" ] || WINDOWS="$(newest 'install-test-*')"
[ -n "$DEBIAN" ] || DEBIAN="$(newest 'debian-test-*')"
[ -n "$DEBIAN2" ] || DEBIAN2="$(second_newest 'debian-test-*')"
[ -n "$FEDORA" ] || FEDORA="$(newest 'fedora-test-*')"
[ -n "$UBUNTU" ] || UBUNTU="$(newest 'ubuntu-test-*')"
[ -n "$KALI" ] || KALI="$(newest 'kali-test-*')"
[ -n "$ALMALINUX" ] || ALMALINUX="$(newest 'almalinux-test-*')"
[ -n "$ROCKY" ] || ROCKY="$(newest 'rocky-test-*')"
[ -n "$OPENSUSE" ] || OPENSUSE="$(newest 'opensuse-test-*')"
[ -n "$OUT" ] || OUT="$(mktemp -d "${TMPDIR:-/tmp}/avm-tests-XXXXXX")"
mkdir -p "$OUT"

[ -x "$APP/Contents/MacOS/Guest House" ] || { echo "No Guest House at $APP. Build it first, or pass --app."; exit 1; }
# Not cut off while Guest House is open (2026-10-30, avm-own-copy.sh).
. "$(dirname "$0")/avm-own-copy.sh"
avm_own_copy "$APP" test || { echo "Couldn't make a copy of Guest House for the tests."; exit 1; }
# The lock is taken further down, once it's known that tests will run.
LOCK=""; LOCKED=0
trap '[ -z "$AVM_COPY_DIR" ] || rm -rf "$AVM_COPY_DIR"; if [ "$LOCKED" = 1 ]; then rm -f "$LOCK/pid"; rmdir "$LOCK" 2>/dev/null; fi' EXIT
if [ "$AVM_COPY" != "$APP" ]; then
    echo "Guest House is open, so the tests run from a copy of it with its own identifier. The camera and microphone tests need Guest House's own signature: quit Guest House for those."
    APP="$AVM_COPY"
fi
BIN="$APP/Contents/MacOS/Guest House"

# The tests: name | what it needs | the Guest House arguments.
# Needs: none, windows, debian, debian2 (both Debian machines), another
# Linux by name (ubuntu, fedora, kali, almalinux, rocky, opensuse), downloads.
TESTS=()
add() { TESTS+=("$1|$2|$3"); }
add "unit tests"                       none     "swift-test"
add "accessibility audit"              none     "audit"
add "monitors"                         none     "--test-monitors"
add "windows save and resume"          windows  "--test-save-resume"
add "windows duplicate"                windows  "--test-duplicate"
add "windows send file"                windows  "--test-send-file"
add "windows control socket"           windows  "--test-ctl"
add "windows disk info"                windows  "--test-disk-info"
add "windows printers"                 windows  "--test-printers"
add "windows camera"                   windows  "--test-camera"
add "windows braille bridge"           windows  "--test-hid-bridge --braille"
add "windows agent shutdown"           windows  "--test-agent-shutdown"
add "windows remote desktop"           windows  "--test-remote-desktop"
add "windows guest watch"              windows  "--test-guest-watch"
add "windows blue screen"              windows  "--test-blue-screen"
add "windows install apps"             windows  "--test-install-apps"
add "windows apps helper"              windows  "--test-windows-apps"
add "debian save and resume"           debian   "--test-save-resume"
add "debian duplicate"                 debian   "--test-duplicate"
add "debian send file"                 debian   "--test-send-file"
add "debian shared folder"             debian   "--test-linux-share"
add "debian control socket"            debian   "--test-ctl"
add "debian disk info"                 debian   "--test-disk-info"
add "debian printers"                  debian   "--test-printers"
add "debian camera"                    debian   "--test-camera"
add "debian camera save"               debian   "--test-camera-save"
add "debian microphone"                debian   "--test-microphone"
add "debian hid bridge"                debian   "--test-hid-bridge"
add "debian background mode"           debian   "--test-background"
add "debian agent shutdown"            debian   "--test-agent-shutdown"
add "debian remote desktop"            debian   "--test-remote-desktop"
add "debian two machines"              debian2  "--test-two-machines"
# 20 minutes, so only when asked for: --only stress.
[ -z "$ONLY" ] || add "stress two machines"              debian2  "--test-stress"
add "debian 3d"                        debian   "--test-3d"
add "windows 3d"                       windows  "--test-windows-3d"
# The core tests, on every other Linux (2026-10-31). Fedora's used to be
# disk info alone, its machine on NVMe (no Save there) and its agent kept
# from running programs by SELinux; whatever still fails there says so.
for distro in ubuntu fedora kali almalinux rocky opensuse; do
    nvme=""; [ "$distro" = fedora ] && nvme="$NVME"
    add "$distro save and resume"       "$distro" "--test-save-resume$nvme"
    add "$distro send file"             "$distro" "--test-send-file$nvme"
    add "$distro shared folder"         "$distro" "--test-linux-share$nvme"
    add "$distro control socket"        "$distro" "--test-ctl$nvme"
    add "$distro disk info"             "$distro" "--test-disk-info$nvme"
    add "$distro agent shutdown"        "$distro" "--test-agent-shutdown$nvme"
    add "$distro remote desktop"        "$distro" "--test-remote-desktop$nvme"
done
add "update install"                   downloads "update"
add "tour"                             none     "--test-tour"
add "debian finder send"               debian   "--test-finder-send"
add "windows finder send"              windows  "--test-finder-send"
add "fedora repair"                    fedora   "--test-repair"
add "debian sound in one ear"           debian   "sound-ear"
add "debian looks stuck"                debian   "--test-stuck"
add "debian machine check"              debian   "--test-machine-check"
add "windows machine check"             windows  "--test-machine-check"
add "debian screen reader setup"        debian   "--test-sr-setup"
add "windows screen reader setup"       windows  "--test-sr-setup"
add "debian backup"                     debian   "--test-backup"
add "debian restore undo"               debian   "--test-restore-undo"
add "windows restore undo"              windows  "--test-restore-undo"
add "screen reader downloads"          downloads "--test-screen-readers"

wanted() {
    local name="$1" w
    if [ -n "$ONLY" ]; then
        local hit=0
        # A hyphen stands for a space (2026-10-31): "debian-send" is one test.
        for w in $ONLY; do w="${w//-/ }"; case "$name" in *"$w"*) hit=1 ;; esac; done
        [ $hit = 1 ] || return 1
    fi
    for w in $SKIP; do w="${w//-/ }"; case "$name" in *"$w"*) return 1 ;; esac; done
    return 0
}

machine_for() {
    case "$1" in
        windows) echo "$WINDOWS" ;;
        debian|debian2) echo "$DEBIAN" ;;
        fedora) echo "$FEDORA" ;;
        ubuntu) echo "$UBUNTU" ;;
        kali) echo "$KALI" ;;
        almalinux) echo "$ALMALINUX" ;;
        rocky) echo "$ROCKY" ;;
        opensuse) echo "$OPENSUSE" ;;
        *) echo "" ;;
    esac
}

guest_for() {
    case "$1" in
        windows) echo windows ;;
        debian|debian2) echo debian ;;
        *) echo "$1" ;;
    esac
}

# No test Guest House may still be running from the last test. Only one running a
# test (2026-11-09, third audit of the day #25): the path alone matched a
# build copy the user had open from the same DerivedData.
TEST_AVM="$BIN .*--test-"
wait_for_quiet() {
    local i
    for i in $(seq 1 60); do
        pgrep -f "$TEST_AVM" >/dev/null 2>&1 || return 0
        sleep 1
    done
    echo "   (a Guest House from the last test is still running; stopping it)"
    pkill -f "$TEST_AVM" 2>/dev/null
    sleep 2
}

if [ $LIST = 1 ]; then
    for entry in "${TESTS[@]}"; do
        IFS='|' read -r name needs args <<< "$entry"
        wanted "$name" || continue
        folder="$(machine_for "$needs")"
        case "$needs" in
            none) place="" ;;
            downloads) place="(downloads; --with-downloads)" ;;
            *) place="($(basename "${folder:-missing}"))" ;;
        esac
        printf '   %-34s %s\n' "$name" "$place"
    done
    exit 0
fi

# 2026-12-09, tenth audit #6.16: one run of the tests at a time from one
# Guest House. Two with the same --app took each other's test Guest House
# for a leftover: wait_for_quiet in one stopped the other's test after 60
# seconds. The lock is a folder in the cache named after the app's path,
# holding this run's process number; one left by a run that was cut off is
# taken over. Tools/run-tests-parallel.sh is not held up: each of its
# groups that run side by side has an app of its own.
LOCK="$CACHE/tests-$(printf '%s' "$BIN" | shasum | cut -c1-12).lock"
if ! mkdir "$LOCK" 2>/dev/null; then
    other="$(cat "$LOCK/pid" 2>/dev/null)"
    if [ -z "$other" ]; then sleep 2; other="$(cat "$LOCK/pid" 2>/dev/null)"; fi
    # 2026-12-09, review of the tenth audit's fixes: the lock is held only
    # while its process number belongs to a run of this script. It was
    # asked only whether a process of that number exists (kill -0), and
    # after a run that was cut off, or a restart of the Mac, the number can
    # belong to anything of yours: every run was then refused, with no word
    # on how to get out. ps prints that process's command line, or nothing
    # when there is no such process; a number that isn't one is stale too.
    case "$other" in
        ''|*[!0-9]*) other_command="" ;;
        *) other_command="$(ps -p "$other" -o command= 2>/dev/null || true)" ;;
    esac
    case "$other_command" in
        *run-all-tests*)
            echo "Another run of the tests is using this Guest House (process $other). Nothing was run."
            echo "Next: wait for it to finish, or pass --app with another copy of Guest House. If no other run is going, delete the lock folder $LOCK and run this again."
            exit 1
            ;;
    esac
    rm -f "$LOCK/pid"
    mkdir -p "$LOCK" || { echo "Could not make $LOCK. Nothing was run."; exit 1; }
fi
echo $$ > "$LOCK/pid"
LOCKED=1
# And no test Guest House this run did not start: wait_for_quiet below
# stops whatever matches, and may stop only this run's own.
if pgrep -f "$TEST_AVM" >/dev/null 2>&1; then
    echo "A Guest House test is already running from this app, and this run did not start it. Nothing was run."
    echo "Next: wait for that test to end, then run this again."
    exit 1
fi

# True when a QEMU is running from the machine's folder and stays for ten
# seconds (2026-12-09, tenth audit #6.16). Asked before each test, when
# nothing of this run's is running: such a QEMU is someone else's (an
# install test using --reuse, a machine open in a build copy). The test
# would fail on the locked disk, and the clean-up after it would then stop
# that QEMU, which this run did not start.
machine_in_use() {
    local i
    for i in 1 2 3 4 5; do
        pgrep -f "qemu-system.*$1" >/dev/null 2>&1 || return 1
        sleep 2
    done
    return 0
}

echo "Guest House tests"
echo "   app: $APP"
echo "   Windows: ${WINDOWS:-none}"
echo "   Debian: ${DEBIAN:-none}${DEBIAN2:+, and $DEBIAN2}"
for distro in Ubuntu Fedora Kali AlmaLinux Rocky openSUSE; do
    var="$(echo "$distro" | tr '[:lower:]' '[:upper:]')"
    echo "   $distro: ${!var:-none}"
done
echo "   outputs: $OUT"
echo

RESULTS=()
FAILED=0
SUITE_START=$(date +%s)

run_one() {
    local name="$1" needs="$2" args="$3"
    local safe; safe="$(echo "$name" | tr ' ' '-')"
    local log="$OUT/$safe.txt" err="$OUT/$safe.err"
    # Not an earlier run's verdict (2026-10-29, sixth audit): with --out
    # reused, a test that wrote nothing still read as PASSED.
    rm -f "$log" "$err"
    local start; start=$(date +%s)
    local verdict="NO VERDICT" status=0

    case "$needs" in
        none) ;;
        downloads) [ $DOWNLOADS = 1 ] || { RESULTS+=("$name|SKIPPED|0|needs --with-downloads"); return; } ;;
        *)
            local folder; folder="$(machine_for "$needs")"
            if [ -z "$folder" ] || [ ! -d "$folder" ]; then
                RESULTS+=("$name|SKIPPED|0|no $needs test machine"); return
            fi
            if [ "$needs" = debian2 ] && { [ -z "$DEBIAN2" ] || [ ! -d "$DEBIAN2" ]; }; then
                RESULTS+=("$name|SKIPPED|0|no second Debian machine"); return
            fi
            # Not run, and a failure, not a skip: the suite must not pass
            # with a machine's tests left out because it was busy.
            local busy=""
            if machine_in_use "$folder"; then busy="$folder"
            elif [ "$needs" = debian2 ] && machine_in_use "$DEBIAN2"; then busy="$DEBIAN2"
            fi
            if [ -n "$busy" ]; then
                printf '%s… FAILED (not run)\n' "$name"
                FAILED=$((FAILED + 1))
                RESULTS+=("$name|FAILED|0|not run: a QEMU this run did not start is running from $(basename "$busy"). Wait for it or stop it, then run again")
                return
            fi
            ;;
    esac

    printf '%s… ' "$name"
    case "$args" in
        swift-test)
            (cd "$REPO_ROOT" && swift test --scratch-path "$CACHE/swiftpm" >"$log" 2>"$err")
            status=$?
            if grep -qE "Executed [0-9]+ tests, with [0-9]+ test(s)? skipped and 0 failures|Executed [0-9]+ tests, with 0 failures" "$log" && [ $status = 0 ]; then verdict=PASSED; else verdict=FAILED; fi
            ;;
        sound-ear)
            python3 -I "$REPO_ROOT/Tools/test-sound-ear.py" --app "$APP" --vm "$(machine_for debian)" >"$log" 2>"$err"
            status=$?
            if grep -q "^PASSED" "$log" && [ $status = 0 ]; then verdict=PASSED; else verdict=FAILED; fi
            ;;
        update)
            "$REPO_ROOT/Tools/test-update.sh" --app "$APP" --out "$OUT" >"$log" 2>"$err"
            status=$?
            if grep -q "^PASSED" "$log" && [ $status = 0 ]; then verdict=PASSED; else verdict=FAILED; fi
            ;;
        audit)
            "$REPO_ROOT/Tools/audit-accessibility.sh" --app "$APP" --out "$OUT/audit" >"$log" 2>"$err"
            status=$?
            if grep -q "^0 errors, " "$log" && [ $status = 0 ]; then verdict=PASSED; else verdict=FAILED; fi
            ;;
        *)
            wait_for_quiet
            local folder; folder="$(machine_for "$needs")"
            local extra=()
            if [ -n "$folder" ]; then extra+=(--vm "$folder" --guest "$(guest_for "$needs")"); fi
            if [ "$needs" = debian2 ]; then extra+=(--vm2 "$DEBIAN2" --guest2 debian); fi
            # shellcheck disable=SC2086
            timeout "$LIMIT" open -W -n "$APP" --stdout "$log" --stderr "$err" --args $args ${extra[@]+"${extra[@]}"}
            status=$?
            # open -W has come back before the test ended (2026-10-28: a
            # 4-minute test reported in 3 s): the verdict, or the test's
            # Guest House gone, is what ends the wait, within the limit.
            local waited=$(( $(date +%s) - start ))
            while ! grep -qE "^(PASSED|FAILED)" "$log" 2>/dev/null && pgrep -f "$TEST_AVM" >/dev/null 2>&1 && [ $waited -lt "$LIMIT" ]; do
                sleep 2; waited=$((waited + 2))
            done
            [ $waited -lt "$LIMIT" ] || status=124
            wait_for_quiet
            # A test that failed or timed out can leave its QEMU holding the
            # disk, and the next test on that machine then fails too
            # (2026-11-01 audit). Only this test's machine.
            if [ -n "$folder" ] && pkill -f "qemu-system.*$folder" 2>/dev/null; then
                echo "   (a QEMU from this test was still running; stopped it)" >>"$log"
                sleep 3
            fi
            if [ $status = 124 ]; then verdict="TIMED OUT"
            elif grep -q "^PASSED" "$log" 2>/dev/null; then verdict=PASSED
            elif grep -q "^FAILED" "$log" 2>/dev/null; then verdict=FAILED
            fi
            ;;
    esac
    local took=$(( $(date +%s) - start ))
    local detail=""
    if [ "$verdict" != PASSED ]; then
        detail="$(grep -E "^ *NO  " "$log" 2>/dev/null | sed 's/^ *NO  *//' | head -3 | tr '\n' ';' | sed 's/;$//')"
        FAILED=$((FAILED + 1))
    fi
    # A pass that left something out says what (2026-11-01 audit).
    if [ "$verdict" = PASSED ]; then
        detail="$(grep -E "^ *NOT CHECKED  " "$log" 2>/dev/null | sed 's/^ *NOT CHECKED  */not checked: /' | head -3 | tr '\n' ';' | sed 's/;$//')"
    fi
    printf '%s (%d s)\n' "$verdict" "$took"
    RESULTS+=("$name|$verdict|$took|$detail")
}

for entry in "${TESTS[@]}"; do
    IFS='|' read -r name needs args <<< "$entry"
    wanted "$name" || continue
    run_one "$name" "$needs" "$args"
done

echo
echo "== Report"
passed=0; skipped=0
for r in ${RESULTS[@]+"${RESULTS[@]}"}; do
    IFS='|' read -r name verdict took detail <<< "$r"
    case "$verdict" in PASSED) passed=$((passed + 1)) ;; SKIPPED) skipped=$((skipped + 1)) ;; esac
    printf '   %-10s %-34s %4s s  %s\n' "$verdict" "$name" "$took" "$detail"
done
total=$(( $(date +%s) - SUITE_START ))
echo
echo "$passed passed, $FAILED failed, $skipped skipped, in $((total / 60)) min $((total % 60)) s. Outputs: $OUT"
# Nothing run isn't a pass (2026-11-01 audit).
[ $FAILED = 0 ] && [ "$passed" -gt 0 ]
