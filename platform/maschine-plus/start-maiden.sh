#!/bin/sh
set -eu
ROOT=/data/norns-dev/maiden
. "$(dirname "$0")/runtime-home.sh"
REPO=/data/norns-dev/norns-maschine-plus
mkdir -p "$HOME/dust/data/sources" "$HOME/dust/data/catalogs"
for source in "$ROOT"/maiden/dist/sources/*.json; do
    [ -f "$source" ] || { echo "Missing Maiden release sources" >&2; exit 1; }
    target="$HOME/dust/data/sources/${source##*/}"
    [ -e "$target" ] || cp "$source" "$target"
done
exec "$ROOT/maiden-amd64" --config "$ROOT/maiden/maiden.yaml" server --port 8080 --app "$ROOT/maiden/app/build" --data "$HOME/dust" --doc "$REPO/doc"
