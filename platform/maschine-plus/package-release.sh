#!/bin/bash
set -euo pipefail
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
BASE=/data/norns-dev
REPO=$(readlink -f /home/we/norns)
OUT=${1:?Usage: package-release.sh /absolute/output-directory}
case "$OUT" in /*) ;; *) echo "Output directory must be absolute" >&2; exit 1 ;; esac
[ "$(uname -m)" = x86_64 ] || exit 1
if systemctl is-active --quiet norns-native; then
    echo "Stop Norns before packaging" >&2; exit 1
fi
test -x "$REPO/build/norns/norns"
test -x "$REPO/build/ws-wrapper/ws-wrapper"
test -x "$BASE/maiden/maiden-amd64"
test -x "$BASE/deps/bin/scsynth"
test -x "$BASE/deps/bin/jackd"
version=$(tr -d '[:space:]' < "$REPO/update/version.txt")
[[ "$version" =~ ^[0-9]{6}$ ]]
mkdir -p "$OUT"
stage=$(mktemp -d "$BASE/package-build.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT
mkdir -p "$stage/norns/release" "$stage/norns/maiden"
# Preserve the source and Git metadata needed by the native updater.
cp -a "$REPO/." "$stage/norns/release/"
find "$stage/norns/release" -type d -name __pycache__ -prune -exec rm -rf {} +
cp -a "$BASE/deps" "$stage/norns/deps"
cp -a "$BASE/maiden/maiden" "$stage/norns/maiden/"
cp -a "$BASE/maiden/maiden-amd64" "$stage/norns/maiden/"
# Never package runtime HOME, dust, logs, credentials or build caches outside the release.
rm -f "$stage/norns/maiden/maiden/maiden"
cp "$HERE/application.json" "$stage/norns/application.json"
archive="$OUT/norns-maschine-plus-$version-x86_64.tar.gz"
test ! -e "$archive"
tar --numeric-owner --owner=0 --group=0 -czf "$archive.part" -C "$stage" norns
python3 "$HERE/validate-package.py" "$archive.part"
mv "$archive.part" "$archive"
sha256sum "$archive" > "$archive.sha256"
echo "$archive"
