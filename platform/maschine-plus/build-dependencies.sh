#!/bin/bash
set -euo pipefail
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
BASE=/data/norns-dev
PREFIX=$BASE/deps
[ "$(id -u)" = 0 ] || { echo "Run dependency installation as root" >&2; exit 1; }
[ "$(uname -m)" = x86_64 ] || exit 1
for cmd in git curl gcc g++ make cmake pkg-config python3 autoreconf tar; do
    command -v "$cmd" >/dev/null || { echo "Missing tool: $cmd" >&2; exit 1; }
done
mkdir -p "$PREFIX" "$BASE/dependency-sources" "$BASE/dependency-state"
if [ ! -e /data/local ] && [ ! -L /data/local ]; then
    ln -s "$PREFIX" /data/local
fi
[ "$(readlink -f /data/local)" = "$PREFIX" ] || { echo "Unexpected /data/local; refusing to overwrite" >&2; exit 1; }
. "$HERE/shared-env.sh"
run_stage() {
    local script=$1 marker="$BASE/dependency-state/$1.done"
    if [ -f "$marker" ] && [ "${NORNS_REBUILD_DEPS:-0}" != 1 ]; then
        echo "Skipping completed $script"
        return
    fi
    echo "Building $script"
    bash "$HERE/$script"
    touch "$marker"
}
run_stage build-deps-stage1.sh
run_stage build-deps-stage2.sh
run_stage fix-libmonome.sh
run_stage build-deps-stage3.sh
run_stage build-jack-tools.sh
run_stage build-deps-stage4.sh
run_stage install-sc3-plugins.sh
for pkg in libevdev libgpiod liblo lua53 libmonome avahi-compat-libdns_sd jack; do
    pkg-config --modversion "$pkg"
done
for cmd in jackd jack_lsp jack_connect sclang scsynth; do
    test -x "$PREFIX/bin/$cmd"
done
test -e "$PREFIX/lib/libnng.so"
echo "Native dependency stages complete"
