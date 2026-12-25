#!/bin/sh
set -eu
PREFIX=/data/norns-dev/deps
SRC=/data/norns-dev/dependency-sources/avahi
cd "$SRC"
if [ ! -x configure ]; then NOCONFIGURE=1 ./autogen.sh; fi
BUILD=/data/norns-dev/dependency-sources/avahi-build
mkdir -p "$BUILD"
cd "$BUILD"
"$SRC/configure" --prefix="$PREFIX" --with-distro=none --enable-compat-libdns_sd --disable-qt3 --disable-qt4 --disable-qt5 --disable-gtk --disable-gtk3 --disable-python --disable-mono --disable-monodoc --disable-doxygen-doc --disable-manpages --disable-xmltoman --disable-libdaemon --disable-autoipd --disable-nls
make -C avahi-common -j2
make -C avahi-client -j2
make -C avahi-compat-libdns_sd -j2
make -C avahi-compat-libdns_sd install
PC=$(find "$BUILD" -type f -name avahi-compat-libdns_sd.pc -print -quit)
test -n "$PC"
install -D -m 644 "$PC" "$PREFIX/lib/pkgconfig/avahi-compat-libdns_sd.pc"
test -e "$PREFIX/lib/libdns_sd.so"
PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig:${PKG_CONFIG_PATH:-}" pkg-config --modversion avahi-compat-libdns_sd
