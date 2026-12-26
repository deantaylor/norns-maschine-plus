#!/bin/bash
set -euo pipefail
[ "$(id -u)" = 0 ] || exit 1
ROOT=/data/norns-dev/maiden
VERSION=v1.1.5
mkdir -p "$ROOT"
cd "$ROOT"
if [ ! -f "maiden-$VERSION.tgz" ]; then
    curl -fL "https://github.com/monome/maiden/releases/download/$VERSION/maiden-$VERSION.tgz" -o "maiden-$VERSION.tgz.part"
    mv "maiden-$VERSION.tgz.part" "maiden-$VERSION.tgz"
fi
tar -xzf "maiden-$VERSION.tgz"
test -f maiden/app/build/index.html
test -f maiden/maiden.yaml
test -f maiden/dist/sources/community.json
if [ ! -d source/.git ]; then
    git clone --branch "$VERSION" https://github.com/monome/maiden.git source
fi
cd source
test "$(git rev-parse HEAD)" = "$(git rev-parse "$VERSION^{commit}")"
env GOPATH="$ROOT/go-work" GOCACHE="$ROOT/go-cache" CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -o "$ROOT/maiden-amd64.tmp" .
mv "$ROOT/maiden-amd64.tmp" "$ROOT/maiden-amd64"
test -x "$ROOT/maiden-amd64"
echo "Maiden backend and frontend installed"
