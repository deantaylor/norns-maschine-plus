#!/bin/sh
set -eu
PREFIX=/data/norns-dev/deps
SRC=/data/norns-dev/dependency-sources
JOBS=${JOBS:-2}
export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig:$PREFIX/lib64/pkgconfig:${PKG_CONFIG_PATH:-}"
export CFLAGS="-I$PREFIX/include ${CFLAGS:-}"
export CXXFLAGS="-I$PREFIX/include ${CXXFLAGS:-}"
export LDFLAGS="-L$PREFIX/lib -Wl,-rpath,$PREFIX/lib ${LDFLAGS:-}"
cd "$SRC"
if [ ! -d jack2/.git ]; then
    git clone --depth 1 --branch v1.9.22 https://github.com/jackaudio/jack2.git
fi
cd jack2
python3 waf configure --prefix="$PREFIX" --alsa
python3 waf build -j"$JOBS"
python3 waf install
pkg-config --modversion jack
printf '\nStage 3 complete.\n'
