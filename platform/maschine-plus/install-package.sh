#!/bin/bash
set -euo pipefail
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
BASE=/data/norns-dev
ROOT=$BASE/native-updates
[ "$(id -u)" = 0 ] || { echo "Run as administrator from a trusted checkout" >&2; exit 1; }
[ "$(uname -m)" = x86_64 ] && [ -c /dev/fb0 ] && [ -c /dev/fb1 ] || exit 1
archive=${1:?Usage: install-package.sh ARCHIVE TRUSTED_SHA256}
digest=${2:?Supply independently trusted SHA256}
[[ "$digest" =~ ^[a-fA-F0-9]{64}$ ]] || exit 1
# Initial binary installer deliberately refuses existing installations.
for p in "$BASE/deps" "$BASE/maiden" "$ROOT" /data/local /home/we/norns /etc/systemd/system/norns-native.service; do
    if [ -e "$p" ] || [ -L "$p" ]; then echo "Existing path: $p" >&2; exit 1; fi
done
if systemctl is-active --quiet norns-native || pgrep -x norns >/dev/null; then exit 1; fi
mkdir -p "$BASE"
stage=$(mktemp -d "$BASE/package-install.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT
# Private copy prevents archive substitution between validation and extraction.
cp -- "$archive" "$stage/package.tar.gz"
actual=$(sha256sum "$stage/package.tar.gz")
[ "${actual%% *}" = "${digest,,}" ] || { echo "Digest mismatch" >&2; exit 1; }
python3 "$HERE/validate-package.py" "$stage/package.tar.gz"
for group in audio video dialout input; do getent group "$group" >/dev/null; done
if ! id we >/dev/null 2>&1; then
    useradd -U -M -d /home/we -s /bin/sh -G audio,video,dialout,input we
fi
[ "$(id -u we)" != 0 ] && [ "$(getent passwd we | cut -d: -f6)" = /home/we ] || exit 1
for group in audio video dialout input; do id -nG we | tr ' ' '\n' | grep -qx "$group"; done
. "$HERE/runtime-home.sh"
install -d -o we -g we -m 755 /data/norns-runtime
su -s /bin/bash we -c 'mkdir -p /home/we/dust/audio/tape /home/we/dust/code /home/we/dust/data /home/we/logs'
chmod 711 "$stage"
chmod 644 "$stage/package.tar.gz"
install -d -o we -g we -m 700 "$stage/extracted"
su -s /bin/bash we -c 'tar --no-same-owner --no-same-permissions -xzf "$1/package.tar.gz" -C "$1/extracted"' -- "$stage"
# Package is authenticated by the administrator-supplied digest.
# Never execute package scripts as root.
payload="$stage/extracted/norns"
chown -hR root:root "$payload/deps" "$payload/maiden"
mv "$payload/deps" "$BASE/deps"
mv "$payload/maiden" "$BASE/maiden"
ln -s "$BASE/deps" /data/local
install -d -o we -g we -m 755 "$ROOT"
mv "$payload/release" "$ROOT/release-package"
su -s /bin/bash we -c 'set -e; cd /data/norns-dev/native-updates/release-package; . platform/maschine-plus/shared-env.sh; LD_BIND_NOW=1 ./build/norns/norns --check; test -x build/ws-wrapper/ws-wrapper'
install -m 644 "$HERE/norns-native.service" /etc/systemd/system/norns-native.service
su -s /bin/bash we -c 'ln -s /data/norns-dev/native-updates/release-package /home/we/norns && ln -s /data/norns-dev/native-updates/release-package /data/norns-dev/native-updates/active'
systemctl daemon-reload
echo "Installation complete. Starting Norns for this session."
systemctl start norns-native
