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
# These standalone upstream tools need only the installed JACK library.
mkdir -p "$PREFIX/bin"
cc -O2 '-D__PROJECT_VERSION__="4"' $(pkg-config --cflags jack) tools/connect.c -o "$PREFIX/bin/jack_connect" $(pkg-config --libs jack) -Wl,-rpath,"$PREFIX/lib"
ln -sf jack_connect "$PREFIX/bin/jack_disconnect"
cc -O2 '-D__PROJECT_VERSION__="4"' $(pkg-config --cflags jack) tools/lsp.c -o "$PREFIX/bin/jack_lsp" $(pkg-config --libs jack) -Wl,-rpath,"$PREFIX/lib"
test -x "$PREFIX/bin/jack_connect"
test -x "$PREFIX/bin/jack_lsp"
