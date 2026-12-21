#!/bin/sh
# tools/dev-install.sh -- put this repository into a KoLmafia install, for
# trying it out.
#
#   tools/dev-install.sh [<KoLmafia root>]      (default: ~/KoLmafia)
#
# A normal install is `git checkout` in KoLmafia's own git manager, which takes
# the top-level scripts/ and relay/ folders and nothing else. This script is for
# the machine the repository is being WRITTEN on, where there is no checkout to
# update: it copies the same folders, plus the thing the git manager would never
# carry -- the ASH tests, which have to land in scripts/tests/ for
# `call tests/x.test.ash` to find them.
#
# COPIES, NOT SYMLINKS, and this is the whole reason the script exists.
# Symlinking looks obviously better -- edit the repository, reload the page --
# and KoLmafia refuses it. RelayRequest.sendLocalFile() canonicalises the file
# and the relay directory and compares them:
#
#     String overridePath = override.getCanonicalPath();
#     String relayPath = KoLConstants.RELAY_LOCATION.getCanonicalPath();
#     if (!overridePath.startsWith(relayPath)) { this.sendNotFound(); return; }
#
# getCanonicalPath() resolves symlinks, so a link pointing out of the relay
# folder lands outside relayPath and is served as a 404 -- a path-traversal
# guard doing its job. It hits .css and .js, which are fetched over HTTP, and
# spares .ash, which the script runner loads by another route. So a page comes
# up unstyled with its scripts dead, every ASH file working, and nothing in any
# log saying why. Measured, not guessed.
#
# The cost of copying is that the install goes stale the moment a file is
# edited, and testing a stale install is a real bug that wastes a whole round of
# debugging. The answer is that this is one command: run it after every edit,
# before testing. It prints what it copied so a forgotten run is visible.
#
# No restart needed. RelayRequest caches the File object per filename, not the
# canonical check, and that check runs again on every request.

set -e

REPO=$(cd "$(dirname "$0")/.." && pwd)
ROOT=${1:-$HOME/KoLmafia}

if [ ! -d "$ROOT" ]; then
	echo "no such KoLmafia root: $ROOT" >&2
	exit 1
fi

# A mafia root has settings/ in it by the time it has been run once. Checking
# saves copying a tree of ASH into some unrelated directory typed by mistake.
if [ ! -d "$ROOT/settings" ]; then
	echo "$ROOT has no settings/ -- is that a KoLmafia root that has been run?" >&2
	exit 1
fi

mkdir -p "$ROOT/relay" "$ROOT/scripts/tests"

cp "$REPO"/relay/* "$ROOT/relay/"
cp "$REPO"/scripts/*.ash "$ROOT/scripts/"
cp "$REPO"/tests/*.test.ash "$ROOT/scripts/tests/"

relay=$(ls "$REPO"/relay | wc -l | tr -d ' ')
scripts=$(ls "$REPO"/scripts/*.ash | wc -l | tr -d ' ')
tests=$(ls "$REPO"/tests/*.test.ash | wc -l | tr -d ' ')

echo "installed into $ROOT"
echo "  relay/        $relay"
echo "  scripts/      $scripts"
echo "  scripts/tests $tests"
