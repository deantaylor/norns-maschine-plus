#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$HERE/shared-env.sh"
PREFIX=/data/local
SRC=/data/norns-dev/dependency-sources
cd "$SRC"
if [ ! -d jack-example-tools/.git ]; then
    git clone https://github.com/jackaudio/jack-example-tools.git
fi
cd jack-example-tools
meson setup --prefix="$PREFIX" --libdir=lib --auto-features=disabled build
meson compile -C build -j "${JOBS:-2}"
meson install -C build
test -x "$PREFIX/bin/jack_connect"
test -x "$PREFIX/bin/jack_lsp"
