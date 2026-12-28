#!/bin/bash
set -euo pipefail
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
BASE=/data/norns-dev
ROOT=$BASE/native-updates
RUNTIME=/data/norns-runtime
[ "$(id -u)" = 0 ] || { echo "Run installer as root on the developer image" >&2; exit 1; }
[ "$(uname -m)" = x86_64 ] && [ -c /dev/fb0 ] && [ -c /dev/fb1 ] || { echo "Expected Maschine Plus developer environment" >&2; exit 1; }
for cmd in git go su systemctl useradd getent install flock; do
    command -v "$cmd" >/dev/null || { echo "Missing $cmd" >&2; exit 1; }
done
if systemctl is-active --quiet norns-native || pgrep -x norns >/dev/null; then
    echo "Stop Norns before installing" >&2; exit 1
fi
# Do not replace an existing installation; use the native updater instead.
if [ -e "$ROOT/active" ] || [ -L "$ROOT/active" ] || [ -e /home/we/norns ] || [ -L /home/we/norns ]; then
    echo "Existing Norns installation detected; use the updater" >&2; exit 1
fi
for group in audio video dialout input; do getent group "$group" >/dev/null; done
if ! id we >/dev/null 2>&1; then
    useradd -U -M -d /home/we -s /bin/sh -G audio,video,dialout,input we
fi
[ "$(id -u we)" != 0 ] || exit 1
[ "$(getent passwd we | cut -d: -f6)" = /home/we ] || exit 1
for group in audio video dialout input; do
    id -nG we | tr ' ' '\n' | grep -qx "$group" || { echo "Missing runtime group: $group" >&2; exit 1; }
done
. "$HERE/runtime-home.sh"
install -d -o we -g we -m 755 "$RUNTIME" "$ROOT"
su -s /bin/bash we -c 'mkdir -p /home/we/dust/audio/tape /home/we/dust/code /home/we/dust/data /home/we/logs'
bash "$HERE/build-dependencies.sh"
bash "$HERE/install-maiden.sh"
stage=$(mktemp -d "$ROOT/release-initial.XXXXXX")
# Clone trusted installer checkout as root, then hand only the new release to we.
git clone --no-hardlinks --no-checkout "$REPO" "$stage"
git -C "$stage" checkout --detach "$(git -C "$REPO" rev-parse HEAD)"
git -C "$stage" remote set-url origin https://github.com/deantaylor/norns-maschine-plus.git
chown -hR we:we "$stage"
su -s /bin/bash we -c 'set -e; cd "$1"; export HOME=/home/we; . platform/maschine-plus/shared-env.sh; git submodule update --init --recursive; ./waf configure --maschine-plus; ./waf build; LD_BIND_NOW=1 ./build/norns/norns --check' -- "$stage"
# Install the service from the trusted installer checkout, never from a runtime-owned release.
install -m 644 "$HERE/norns-native.service" /etc/systemd/system/norns-native.service
su -s /bin/bash we -c 'set -e; ln -s "$1" /home/we/norns; ln -s "$1" /data/norns-dev/native-updates/active' -- "$stage"
systemctl daemon-reload
echo "Installation complete. Starting Norns for this session."
systemctl start norns-native
