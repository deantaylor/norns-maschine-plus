#!/bin/sh
# Build initial Norns dependencies into an isolated prefix.
set -eu
BASE=/data/norns-dev
PREFIX=$BASE/deps
SRC=$BASE/dependency-sources
JOBS=${JOBS:-2}
mkdir -p "$PREFIX" "$SRC"
export PATH="$PREFIX/bin:$PATH"
export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig:$PREFIX/lib64/pkgconfig:$PREFIX/share/pkgconfig:${PKG_CONFIG_PATH:-}"
export CPPFLAGS="-I$PREFIX/include ${CPPFLAGS:-}"
export LDFLAGS="-L$PREFIX/lib -L$PREFIX/lib64 -Wl,-rpath,$PREFIX/lib -Wl,-rpath,$PREFIX/lib64 ${LDFLAGS:-}"
export CMAKE_PREFIX_PATH="$PREFIX"
fetch() {
    name=$1 url=$2 tag=$3
    if [ ! -d "$SRC/$name/.git" ]; then
        git clone --depth 1 --branch "$tag" "$url" "$SRC/$name"
    fi
    cd "$SRC/$name"
    test "$(git describe --tags --exact-match HEAD)" = "$tag"
}
autobuild() {
    if [ ! -x ./configure ]; then autoreconf -fi; fi
    ./configure --prefix="$PREFIX" "$@"
    make -j"$JOBS"
    make install
}
fetch libevdev https://gitlab.freedesktop.org/libevdev/libevdev.git libevdev-1.13.3
autobuild --disable-tests
pkg-config --exists libevdev
cd "$SRC"
if [ ! -f libgpiod-1.6.4.tar.xz ]; then
    curl -fL https://www.kernel.org/pub/software/libs/libgpiod/libgpiod-1.6.4.tar.xz -o libgpiod-1.6.4.tar.xz
fi
tar -xf libgpiod-1.6.4.tar.xz
cd libgpiod-1.6.4
autobuild --disable-tools
pkg-config --exists libgpiod
fetch liblo https://github.com/radarsat1/liblo.git 0.32
autobuild --disable-doc
pkg-config --exists liblo
fetch nng https://github.com/nanomsg/nng.git v1.8.0
cmake -S . -B build -DCMAKE_INSTALL_PREFIX="$PREFIX" -DCMAKE_INSTALL_LIBDIR=lib -DBUILD_SHARED_LIBS=ON -DNNG_TESTS=OFF -DNNG_TOOLS=OFF
cmake --build build -j"$JOBS"
cmake --install build
for p in libevdev libgpiod liblo; do pkg-config --modversion "$p"; done
 test -f "$PREFIX/include/nng/nng.h"
 test -e "$PREFIX/lib/libnng.so"
printf '\nInitial dependency stage complete.\n'
