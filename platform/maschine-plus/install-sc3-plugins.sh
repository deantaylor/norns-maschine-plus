#!/bin/bash
set -euo pipefail
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$HERE/shared-env.sh"
ROOT=/data/norns-dev/dependency-sources
PREFIX=/data/norns-dev/deps
SC="$ROOT/supercollider"
PLUGINS="$ROOT/sc3-plugins"
test -f "$SC/include/plugin_interface/SC_PlugIn.h"
if [ ! -d "$PLUGINS/.git" ]; then
    git clone --depth 1 --recursive --branch Version-3.13.0 https://github.com/supercollider/sc3-plugins.git "$PLUGINS"
fi
test "$(git -C "$PLUGINS" rev-parse HEAD)" = "$(git -C "$PLUGINS" rev-parse 'Version-3.13.0^{commit}')"
git -C "$PLUGINS" submodule update --init --recursive
cmake -S "$PLUGINS" -B "$PLUGINS/build-maschine-plus" -DSC_PATH="$SC" -DCMAKE_INSTALL_PREFIX="$PREFIX" -DCMAKE_BUILD_TYPE=Release -DNATIVE=OFF -DSUPERNOVA=OFF
cmake --build "$PLUGINS/build-maschine-plus" --parallel 2
cmake --install "$PLUGINS/build-maschine-plus"
