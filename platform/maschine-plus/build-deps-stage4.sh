#!/bin/sh
set -eu
PREFIX=/data/norns-dev/deps
SRC=/data/norns-dev/dependency-sources
JOBS=${JOBS:-2}
export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig:$PREFIX/lib64/pkgconfig:${PKG_CONFIG_PATH:-}"
export PATH="$PREFIX/bin:$PATH"
export LD_LIBRARY_PATH="$PREFIX/lib:$PREFIX/lib64:${LD_LIBRARY_PATH:-}"
cd "$SRC"
if [ ! -d supercollider/.git ]; then
    git clone --depth 1 --branch Version-3.13.0 --recurse-submodules --shallow-submodules https://github.com/supercollider/supercollider.git
fi
cd supercollider
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX" -DCMAKE_PREFIX_PATH="$PREFIX" -DNO_X11=ON -DSC_QT=OFF -DSC_IDE=OFF -DSC_EL=OFF -DSC_VIM=OFF -DSC_ED=OFF -DSC_TESTS=OFF -DSUPERNOVA=OFF -DNATIVE=OFF -DSYSTEM_BOOST=OFF -DAUDIOAPI=jack -DCMAKE_INSTALL_RPATH="$PREFIX/lib;$PREFIX/lib64"
cmake --build build -j"$JOBS"
cmake --install build
test -x "$PREFIX/bin/scsynth"
test -x "$PREFIX/bin/sclang"
printf '\nStage 4 complete.\n'
