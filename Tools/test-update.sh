#!/bin/bash
# test-update.sh
# Guest House — accessible virtual machines
#
# An update really installing (2026-11-01, UpdateTestJob.swift). Makes a copy
# of the app that calls itself version 0.0.1, lets Sparkle in it find the
# newest release in the feed installed copies read, download it, check its
# signature and install it over the copy; then checks what's there. Run it
# after publishing, or give it a feed that names a release to try beforehand.
#
#   Tools/test-update.sh [--app PATH] [--feed URL] [--early] [--poll SECONDS] [--out FOLDER]
#
# Downloads the whole update, about 100 MB. Touches nothing of Guest House's
# own: the copy has an identifier of its own, so its settings and Sparkle's
# download are its own too, and both are removed afterwards.

set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CACHE="$HOME/Library/Caches/AVM-build"
APP="$CACHE/dd-check/Build/Products/Debug/Guest House.app"
FEED=""
OUT=""
EARLY=()
POLL=()
while [ $# -gt 0 ]; do
    case "$1" in
        --app) APP="$2"; shift 2 ;;
        --feed) FEED="$2"; shift 2 ;;
        --early) EARLY=(-AVMEarlyUpdates YES); shift ;;
        --poll) POLL=(--poll "$2" -SUAutomaticallyUpdate NO); shift 2 ;;
        --out) OUT="$2"; shift 2 ;;
        *) echo "Unknown option: $1"; exit 64 ;;
    esac
done
[ -x "$APP/Contents/MacOS/Guest House" ] || { echo "FAILED: no Guest House at $APP."; exit 1; }

WORK="$(mktemp -d "$CACHE/update-test.XXXXXX")"
TEST_ID=""
# The copy's own settings and Sparkle's download, and nothing else: only an
# identifier this script made, which ends in .updatetest.
forget_copy() {
    case "$TEST_ID" in
        ?*.updatetest)
            defaults delete "$TEST_ID" >/dev/null 2>&1
            rm -rf "$HOME/Library/Caches/$TEST_ID"
            ;;
    esac
}
trap 'rm -rf "$WORK"; forget_copy' EXIT
# 2026-12-09, tenth audit #6.10: the copy was Guest House by identifier, so
# Sparkle in it read and wrote Guest House's own settings (the time of the
# last check; with --poll, automatic checks turned on whatever Settings
# said; without it, perhaps turned off) and downloaded into its cache. Now
# the copy's identifier is Guest House's with .updatetest after it. Sparkle
# finds the app inside an update by the installed copy's file name, or
# else by its identifier (SUInstaller.m), and the update zip holds AVM.app:
# so the copy is named AVM.app, as copies from before the rename are.
COPY="$WORK/AVM.app"
ditto "$APP" "$COPY" || { echo "FAILED: couldn't copy the app."; exit 1; }
PLIST="$COPY/Contents/Info.plist"
REAL_ID="$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$PLIST" 2>/dev/null)"
[ -n "$REAL_ID" ] || { echo "FAILED: the app at $APP has no bundle identifier."; exit 1; }
TEST_ID="$REAL_ID.updatetest"
forget_copy   # what a run that was cut off may have left
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $TEST_ID" -c "Set :CFBundleShortVersionString 0.0.1" -c "Set :CFBundleVersion 1" "$PLIST" \
    || { echo "FAILED: couldn't give the copy its own identifier and version."; exit 1; }
# The same signer as the app, as the outer signature no longer matches.
IDENTITY="$(codesign -dvv "$APP" 2>&1 | sed -nE 's/^Authority=(.*)$/\1/p' | sed -n 1p)"
ENTITLEMENTS="$WORK/app.entitlements"
codesign -d --entitlements - --xml "$APP" 2>/dev/null > "$ENTITLEMENTS"
codesign --force --options runtime --entitlements "$ENTITLEMENTS" --sign "${IDENTITY:--}" "$COPY" 2>/dev/null \
    || { echo "FAILED: couldn't sign the copy (is the Mac unlocked?)."; exit 1; }
echo "== The copy says it's 0.0.1, with the identifier $TEST_ID, signed by ${IDENTITY:-nobody}"

LOG="${OUT:-$WORK}/update-job.txt"
"$COPY/Contents/MacOS/Guest House" --test-update ${FEED:+--feed "$FEED"} ${POLL[@]+"${POLL[@]}"} ${EARLY[@]+"${EARLY[@]}"} > "$LOG" 2>/dev/null &
JOB=$!
INSTALLED=""
for _ in $(seq 1 240); do
    INSTALLED="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$PLIST" 2>/dev/null)"
    [ -n "$INSTALLED" ] && [ "$INSTALLED" != "0.0.1" ] && break
    grep -q "^FAILED" "$LOG" 2>/dev/null && break
    sleep 5
done
kill "$JOB" 2>/dev/null
grep -E "^   " "$LOG"

FAILED=0
check() { if [ "$2" = 0 ]; then echo "   yes  $1"; else echo "   NO   $1"; FAILED=1; fi; }
[ -n "$INSTALLED" ] && [ "$INSTALLED" != "0.0.1" ]; check "the copy is now ${INSTALLED:-unknown}" $?
sleep 3
codesign --verify --deep --strict "$COPY" 2>/dev/null; check "its signature is whole" $?
spctl -a -t exec "$COPY" 2>/dev/null; check "Gatekeeper accepts it" $?
[ -x "$COPY/Contents/Resources/qemu-system-aarch64" ]; check "it has QEMU" $?

if [ $FAILED = 0 ]; then echo "PASSED"; else echo "FAILED"; fi
exit $FAILED
