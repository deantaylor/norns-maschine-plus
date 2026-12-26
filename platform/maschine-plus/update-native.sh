#!/bin/bash
set -euo pipefail
[ "$(id -un)" = we ] || { echo 'Native updates must run as we' >&2; exit 1; }
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
. "$HERE/shared-env.sh"
ROOT=/data/norns-dev/native-updates
mkdir -p "$ROOT"
command -v flock >/dev/null || { echo "Missing flock" >&2; exit 1; }
exec 9>"$ROOT/update.lock"
flock -n 9 || { echo "Another native update is running" >&2; exit 1; }
[ ! -e "$ROOT/pending" ] || { echo "An update is already pending activation" >&2; exit 1; }
version=${1:-}
[[ "$version" = reinstall || "$version" =~ ^[0-9]{6}$ ]] || exit 1
stage=$(mktemp -d "$ROOT/release-$version.XXXXXX")
ok=0
trap 'if [ "$ok" = 0 ]; then echo "native update failed; current installation unchanged; failed stage: $stage" >&2; fi' EXIT
exec 3>&1
exec >>"$HOME/logs/native-update.log" 2>&1
git -C "$REPO" diff --quiet
git -C "$REPO" diff --cached --quiet
git clone --no-hardlinks --no-checkout "$REPO" "$stage"
git -C "$stage" remote set-url origin https://github.com/deantaylor/norns-maschine-plus.git
git -C "$stage" checkout --detach "$(git -C "$REPO" rev-parse HEAD)"
if [ "$version" != reinstall ]; then
 git -C "$stage" fetch --no-recurse-submodules https://github.com/deantaylor/norns-maschine-plus.git maschine-plus-native
patches=$(git -C "$stage" rev-parse FETCH_HEAD)
git -C "$stage" -c user.name="Norns native updater" -c user.email="native-update@localhost" merge --no-edit "$patches"
git -C "$stage" fetch https://github.com/monome/norns.git main
upstream=$(git -C "$stage" rev-parse FETCH_HEAD)
# Find the official commit that introduced the requested release version.
target=
while read -r commit; do
    if [ "$(git -C "$stage" show "$commit:update/version.txt" 2>/dev/null | tr -d '[:space:]')" = "$version" ]; then
        target=$commit
        break
    fi
done < <(git -C "$stage" log --first-parent --format=%H "$upstream" -- update/version.txt)
test -n "$target"
current=$(git -C "$stage" show HEAD:update/version.txt | tr -d '[:space:]')
[[ "$current" =~ ^[0-9]{6}$ ]]
if (( 10#$version > 10#$current )); then
    git -C "$stage" merge-base HEAD "$target" >/dev/null
    git -C "$stage" -c user.name="Norns native updater" -c user.email="native-update@localhost" merge --no-edit "$target"
else
    echo "Keeping current upstream build $current (requested $version)"
fi
installed=$(git -C "$REPO" show HEAD:update/version.txt | tr -d '[:space:]')
candidate=$(git -C "$stage" show HEAD:update/version.txt | tr -d '[:space:]')
[[ "$installed" =~ ^[0-9]{6}$ && "$candidate" =~ ^[0-9]{6}$ ]]
(( 10#$candidate >= 10#$installed ))
if [ "$(git -C "$stage" rev-parse HEAD^{tree})" = "$(git -C "$REPO" rev-parse HEAD^{tree})" ]; then
    ok=1
    echo "native-update: unchanged" >&3
    exit 0
fi
fi
 git -C "$stage" submodule update --init --recursive
cd "$stage"
test -f platform/maschine-plus/start.sh
test -f platform/maschine-plus/update-native.sh
./waf configure --maschine-plus
./waf build
LD_BIND_NOW=1 ./build/norns/norns --check
printf '%s\n' "$stage" > "$ROOT/pending.tmp"
mv "$ROOT/pending.tmp" "$ROOT/pending"
ok=1
echo "native-update: ok" >&3
