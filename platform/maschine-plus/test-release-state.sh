#!/bin/bash
set -euo pipefail
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
sandbox=$(mktemp -d)
trap 'rm -rf -- "$sandbox"' EXIT
export HOME="$sandbox/home"
UPDATE_ROOT="$sandbox/releases"
mkdir -p "$HOME" "$UPDATE_ROOT"
. "$HERE/release-state.sh"
old="$UPDATE_ROOT/release-old"
new="$UPDATE_ROOT/release-new"
for release in "$old" "$new"; do
    mkdir -p "$release/build/norns" "$release/platform/maschine-plus"
    touch "$release/build/norns/norns" "$release/platform/maschine-plus/start.sh"
    chmod +x "$release/build/norns/norns"
done
assert_link() { test "$(readlink -f "$1")" = "$2"; }
native_release_valid "$old"
if native_release_valid "$sandbox"; then exit 1; fi
ln -s "$sandbox" "$UPDATE_ROOT/release-escape"
if native_release_valid "$UPDATE_ROOT/release-escape"; then exit 1; fi
native_link "$old" "$UPDATE_ROOT/active"
native_link "$old" "$HOME/norns"
native_recover_trial
assert_link "$HOME/norns" "$old"
# Interrupted between the two link replacements.
printf '%s\n' "$old" > "$UPDATE_ROOT/trial-in-progress"
native_link "$new" "$UPDATE_ROOT/active"
native_recover_trial
assert_link "$UPDATE_ROOT/active" "$old"
assert_link "$HOME/norns" "$old"
test ! -e "$UPDATE_ROOT/trial-in-progress"
# Interrupted after both links changed, before startup confirmation.
printf '%s\n' "$old" > "$UPDATE_ROOT/trial-in-progress"
native_link "$new" "$UPDATE_ROOT/active"
native_link "$new" "$HOME/norns"
touch "$UPDATE_ROOT/pending"
native_recover_trial
assert_link "$UPDATE_ROOT/active" "$old"
assert_link "$HOME/norns" "$old"
test ! -e "$UPDATE_ROOT/pending"
# Confirmed trial survives interruption.
printf '%s\n' "$old" > "$UPDATE_ROOT/trial-in-progress"
native_link "$new" "$UPDATE_ROOT/active"
native_link "$new" "$HOME/norns"
touch "$UPDATE_ROOT/trial-ready"
native_recover_trial
assert_link "$UPDATE_ROOT/active" "$new"
assert_link "$HOME/norns" "$new"
test ! -e "$UPDATE_ROOT/trial-in-progress"
echo "Release recovery tests passed"
