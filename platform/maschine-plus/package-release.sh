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
# Keep tracked upstream files intact for clean Git updates, including examples.
# Remove only generated build diagnostics and inactive Git hook templates.
rm -f "$stage/norns/release/build/config.log"
find "$stage/norns/release/.git" -type f -path '*/hooks/*.sample' -delete
# Refuse active hooks rather than distributing executable local policy.
if find "$stage/norns/release/.git" -type f -path '*/hooks/*' -print -quit | grep -q .; then
    echo "Unexpected Git hooks in release; audit before packaging" >&2; exit 1
fi
# Reject local Git settings that could redirect execution or expose credentials.
while IFS= read -r -d '' cfg; do
    if git config --file "$cfg" --name-only --list | grep -Ei '^(credential\.|include\.|includeif\.|url\.|http\.|core\.(hookspath|sshcommand|fsmonitor|worktree)|filter\.|alias\.)' | grep -Eiv '^core\.worktree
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
 | grep -q .; then
        echo "Unexpected Git configuration: $cfg" >&2; exit 1
    fi
done < <(find "$stage/norns/release/.git" -type f -name config -print0)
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
