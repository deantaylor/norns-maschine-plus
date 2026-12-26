#!/bin/bash
set -u
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$HERE/shared-env.sh"
fail=0
check() {
    local label=$1
    shift
    if "$@" >/dev/null 2>&1; then
        printf 'OK   %s\n' "$label"
    else
        printf 'FAIL %s\n' "$label"
        fail=1
    fi
}
check "Runtime user" id we
check "Runtime home" test -d /home/we/dust
check "Active release" test -x /home/we/norns/build/norns/norns
check "Active release link" test -L /data/norns-dev/native-updates/active
check "WebSocket wrapper" test -x /home/we/norns/build/ws-wrapper/ws-wrapper
check "Maiden backend" test -x /data/norns-dev/maiden/maiden-amd64
check "Maiden frontend" test -f /data/norns-dev/maiden/maiden/app/build/index.html
check "Service installed" test -f /etc/systemd/system/norns-native.service
for pkg in libevdev libgpiod liblo lua53 libmonome avahi-compat-libdns_sd jack; do
    check "$pkg" pkg-config --exists "$pkg"
done
for cmd in jackd jack_lsp jack_connect sclang scsynth; do
    check "$cmd" command -v "$cmd"
done
if systemctl is-active --quiet norns-native; then
    systemctl show norns-native -p User -p LimitRTPRIO -p LimitMEMLOCK -p ActiveState
    ps -eo user,pid,comm | grep -E 'norns|jackd|sclang|scsynth|maiden|ws-wrapper' || true
else
    echo "Runtime stopped; live checks skipped"
fi
exit "$fail"
