#!/bin/bash
# promote-release.sh
# Guest House — accessible virtual machines
#
# Offers an early release to everyone (2026-11-02): takes its early mark out of
# appcast.xml, and makes it GitHub's latest release, which the website links to.
#
#   Tools/promote-release.sh <version>
#
# On main, level with GitHub, as publish-release.sh is.
#
# In this order (2026-12-09, tenth audit #6.11): the feed is changed in a
# copy and checked, then committed and pushed, and GitHub's release is
# changed last. It used to change GitHub between the edit and the commit
# with no word on a failure: gh failing left appcast.xml edited, and a
# second run then stopped at "isn't marked early". Now every failure says
# what was and wasn't changed, and a second run goes on from where the
# first stopped.
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_SLUG="${AVM_REPO:-amenathomas1997/guest-house}"
VERSION="${1:-}"
[ -n "$VERSION" ] && [ $# -eq 1 ] || { echo "Usage: $0 <version>"; exit 64; }

fail() {
    echo "FAILED: $1"
    if [ -n "${2:-}" ]; then echo "Next: $2"; fi
    exit 1
}

[ "$(git -C "$REPO_ROOT" branch --show-current)" = main ] || fail "This checkout isn't on main. Nothing was changed." "git checkout main, then run this again."
git -C "$REPO_ROOT" diff --quiet HEAD -- appcast.xml || fail "appcast.xml has changes that aren't committed. Nothing was changed." "Commit them, or undo them with git checkout -- appcast.xml, then run this again."
git -C "$REPO_ROOT" fetch -q origin main || fail "Could not reach GitHub to compare main. Nothing was changed." "Check the network, then run this again."
[ "$(git -C "$REPO_ROOT" rev-parse HEAD)" = "$(git -C "$REPO_ROOT" rev-parse origin/main)" ] || fail "main isn't level with GitHub. Nothing was changed." "git pull or git push until git status says it is up to date, then run this again."
gh release view "v$VERSION" --repo "$REPO_SLUG" >/dev/null 2>&1 || fail "GitHub has no release v$VERSION, or gh can't reach it. Nothing was changed." "Check the version number and gh auth status, then run this again."

# The feed without the early mark, in a copy. "early" when the mark was
# there, "everyone" when the entry is there without it (an earlier run got
# that far, or the version was never early: told apart below, by what
# GitHub shows), and a failure when the feed has no such entry.
NEW_FEED="$(mktemp "${TMPDIR:-/tmp}/avm-appcast.XXXXXX")"
trap 'rm -f "$NEW_FEED"' EXIT
STATE="$(python3 - "$REPO_ROOT/appcast.xml" "$VERSION" "$NEW_FEED" <<'PY'
import re, sys
path, version, out = sys.argv[1:4]
text = open(path).read()
entry = "<sparkle:shortVersionString>" + version + "<"
mark = re.compile(r"[ \t]*<sparkle:channel>early</sparkle:channel>\n([ \t]*)" + re.escape(entry))
new, count = mark.subn(lambda m: m.group(1) + entry, text)
if count == 1:
    open(out, "w").write(new)
    print("early")
elif count == 0 and text.count(entry) == 1:
    print("everyone")
else:
    sys.exit(1)
PY
)" || fail "appcast.xml has no single entry for $VERSION. Nothing was changed." "Check the version number against appcast.xml."

if [ "$STATE" = "early" ]; then
    xmllint --noout "$NEW_FEED" || fail "The feed without the early mark is not valid XML. Nothing was changed." "Look at appcast.xml's entry for $VERSION."
    cp "$NEW_FEED" "$REPO_ROOT/appcast.xml" || fail "Could not write appcast.xml. Nothing else was changed." "Run git checkout -- appcast.xml, then this again."
    if ! git -C "$REPO_ROOT" commit -q -m "Appcast: v$VERSION for everyone" -- appcast.xml; then
        git -C "$REPO_ROOT" checkout -- appcast.xml || true
        fail "Could not commit appcast.xml. It was put back; nothing was changed." "Read git's message above, then run this again."
    fi
    git -C "$REPO_ROOT" push -q || fail "The feed's change is committed here but could not be pushed, so no one is offered $VERSION yet, and GitHub's release is unchanged." \
        "Run git push. When it has worked, run Tools/promote-release.sh $VERSION again: it then only changes GitHub's release."
    echo "The feed offers $VERSION to everyone."
else
    # 2026-12-09, review of the tenth audit's fixes: only a release GitHub
    # still shows as early is left to change. Without this look, a version
    # that was for everyone long ago (a mistyped number, an older release)
    # came this way too, and the line below made that old release GitHub's
    # latest, the one the website links to, and said it had worked.
    EARLY_ON_GITHUB="$(gh release view "v$VERSION" --repo "$REPO_SLUG" --json isPrerelease --jq .isPrerelease 2>/dev/null)" \
        || fail "The feed already offers $VERSION to everyone, but gh could not say whether GitHub still shows it as an early release. Nothing was changed." \
                "Check gh auth status and the network, then run this again."
    if [ "$EARLY_ON_GITHUB" != "true" ]; then
        echo "Nothing to do: the feed already offers $VERSION to everyone, and GitHub does not show it as an early release. Nothing was changed."
        echo "Next: if you meant another version, check the number against appcast.xml and run this again with it."
        exit 0
    fi
    echo "The feed already offers $VERSION to everyone; only GitHub's release is left."
fi

# GitHub last: until the feed is pushed, nothing public has changed.
gh release edit "v$VERSION" --repo "$REPO_SLUG" --prerelease=false --latest >/dev/null \
    || fail "The feed offers $VERSION to everyone, but GitHub still shows it as an early release, so the website's link is to the release before it." \
            "Run Tools/promote-release.sh $VERSION again: it then only changes GitHub's release."
echo "Installed copies of Guest House will be offered $VERSION, and it is GitHub's latest release."
