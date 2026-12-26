#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
BASE=/data/norns-dev
PREFIX=$BASE/deps
SRC=$BASE/dependency-sources
JOBS=${JOBS:-2}
mkdir -p "$SRC"
export PATH="$PREFIX/bin:$PATH"
export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig:$PREFIX/lib64/pkgconfig:$PREFIX/share/pkgconfig:${PKG_CONFIG_PATH:-}"
export CPPFLAGS="-I$PREFIX/include ${CPPFLAGS:-}"
export LDFLAGS="-L$PREFIX/lib -Wl,-rpath,$PREFIX/lib ${LDFLAGS:-}"
cd "$SRC"
if [ ! -f lua-5.3.6.tar.gz ]; then
    curl -fL https://www.lua.org/ftp/lua-5.3.6.tar.gz -o lua-5.3.6.tar.gz
fi
tar -xzf lua-5.3.6.tar.gz
cd lua-5.3.6
make -j"$JOBS" linux MYCFLAGS=-fPIC
make install INSTALL_TOP="$PREFIX"
mkdir -p "$PREFIX/lib/pkgconfig"
cat > "$PREFIX/lib/pkgconfig/lua53.pc" <<PC
prefix=$PREFIX
libdir=\${prefix}/lib
includedir=\${prefix}/include
Name: Lua
Description: Lua 5.3
Version: 5.3.6
Libs: -L\${libdir} -llua -lm -ldl
Cflags: -I\${includedir}
PC
cd "$SRC"
if [ ! -d libmonome/.git ]; then
    git clone --branch v1.4.11 https://github.com/monome/libmonome.git
fi
cd libmonome
test "$(git rev-parse HEAD)" = "$(git rev-parse 'v1.4.11^{commit}')"
python3 waf configure --prefix="$PREFIX"
python3 waf build -j"$JOBS"
python3 waf install
test -e "$PREFIX/lib/libmonome.so"
test -f "$PREFIX/include/monome.h"
cat > "$PREFIX/lib/pkgconfig/libmonome.pc" <<PC
prefix=$PREFIX
libdir=\${prefix}/lib
includedir=\${prefix}/include
Name: libmonome
Description: Monome device library
Version: 1.4.11
Libs: -L\${libdir} -lmonome
Cflags: -I\${includedir}
PC
pkg-config --exists libmonome
cd "$SRC"
if [ ! -d avahi/.git ]; then
    git clone --depth 1 --branch v0.8 https://github.com/avahi/avahi.git
fi
sh "$HERE/build-dns-sd.sh"
printf '\nStage 2 complete.\n'
