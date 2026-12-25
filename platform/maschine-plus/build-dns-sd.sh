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
test -e "$PREFIX/lib/libdns_sd.so"
test -f "$PREFIX/include/avahi-compat-libdns_sd/dns_sd.h"
mkdir -p "$PREFIX/lib/pkgconfig"
cat > "$PREFIX/lib/pkgconfig/avahi-compat-libdns_sd.pc" <<PC
prefix=$PREFIX
libdir=\${prefix}/lib
includedir=\${prefix}/include/avahi-compat-libdns_sd
Name: avahi-compat-libdns_sd
Description: Avahi Bonjour compatibility library
Version: 0.8
Libs: -L\${libdir} -ldns_sd
Cflags: -I\${includedir}
PC
PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig:${PKG_CONFIG_PATH:-}" pkg-config --modversion avahi-compat-libdns_sd
