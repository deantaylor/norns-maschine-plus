#!/bin/bash
set -eu
if [ "$(id -un)" != we ]; then
    echo 'Start Norns with systemctl start norns-native (runtime must run as we).' >&2
    exit 1
fi
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
. "$HERE/shared-env.sh"
. "$HERE/runtime-home.sh"
export NORNS_MASCHINE_PLUS_RESTART=1
UPDATE_ROOT=/data/norns-dev/native-updates
. "$HERE/release-state.sh"
if [ -z "${NORNS_NATIVE_TRIAL:-}" ]; then
    native_recover_trial
fi
# Follow the active staged release when invoked from the original checkout.
if [ -L "$UPDATE_ROOT/active" ]; then
    ACTIVE=$(readlink -f "$UPDATE_ROOT/active")
    if [ "$ACTIVE" != "$REPO" ]; then exec bash "$ACTIVE/platform/maschine-plus/start.sh"; fi
fi
mkdir -p "$HOME/dust/audio/tape" "$HOME/dust/code" "$HOME/dust/data" "$HOME/.local/share/SuperCollider/Extensions" "$HOME/.config/SuperCollider" "$HOME/logs"
if [ ! -e "$HOME/norns" ]; then ln -s "$REPO" "$HOME/norns"; fi
cp "$HERE/matronrc.lua" "$HOME/matronrc.lua"
cp "$REPO/sc/norns-config.sc" "$HOME/.local/share/SuperCollider/Extensions/"
# Normalize legacy runtime aliases before Norns registers its class paths.
SC_CONFIG="$HOME/.config/SuperCollider/sclang_conf.yaml"
if [ -f "$SC_CONFIG" ] && grep -q '/data/norns-runtime/' "$SC_CONFIG"; then
    cp -p "$SC_CONFIG" "$SC_CONFIG.pre-home-migration"
    sed 's|/data/norns-runtime/|/home/we/|g' "$SC_CONFIG" | awk '!/^[[:space:]]*-[[:space:]]*\/home\/we\// || !seen[$0]++' > "$SC_CONFIG.tmp"
    mv "$SC_CONFIG.tmp" "$SC_CONFIG"
fi
# Preconfigure class paths so the first sclang launch loads Norns.
if [ ! -f "$HOME/.config/SuperCollider/sclang_conf.yaml" ]; then
    printf 'includePaths:\n  - %s/norns/sc/core\n  - %s/norns/sc/engines\n  - %s/dust\nexcludePaths: []\npostInlineWarnings: false\n' "$HOME" "$HOME" "$HOME" > "$HOME/.config/SuperCollider/sclang_conf.yaml"
fi
for cmd in setsid jackd jack_lsp jack_connect sclang; do command -v "$cmd" >/dev/null || { echo "Missing $cmd"; exit 1; }; done
test -x "$REPO/build/norns/norns"
WRAPPER="$REPO/build/ws-wrapper/ws-wrapper"
test -x "$WRAPPER"
# Consoles execute code as we; expose them on the network as on stock Norns.
CONSOLE_HOST=${NORNS_CONSOLE_HOST:-0.0.0.0}
if pgrep -x norns >/dev/null || pgrep -x sclang >/dev/null || pgrep -x jackd >/dev/null; then
    echo "Stop existing Norns, SuperCollider and JACK processes before launching."
    exit 1
fi
# Stock Norns reads HOME/version.txt, not the source tree's version file.
version=$(tr -d '[:space:]' < "$REPO/update/version.txt")
[[ "$version" =~ ^[0-9]{6}$ ]] || { echo "Invalid Norns build version"; exit 1; }
printf '%s\n' "$version" > "$HOME/version.txt.tmp"
mv "$HOME/version.txt.tmp" "$HOME/version.txt"
JACK_PID= SC_PID= NORNS_PID= MAIDEN_PID=
stop_runtime() {
    for p in "$MAIDEN_PID" "$NORNS_PID" "$SC_PID" "$JACK_PID"; do
        if [ -n "$p" ]; then
            kill -TERM -- "-$p" 2>/dev/null || true
            wait "$p" 2>/dev/null || true
        fi
    done
    MAIDEN_PID= NORNS_PID= SC_PID= JACK_PID=
}
cleanup() {
    trap - EXIT INT TERM
    stop_runtime
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
if systemctl is-active --quiet ni-maschine-plus-demo; then
    echo "NI demo is active; use the norns-native service." >&2
    exit 1
fi
while true; do
    setsid jackd -R -d alsa -d hw:Plus -r 48000 -p 128 -n 2 >"$HOME/logs/jack.log" 2>&1 &
    JACK_PID=$!
    for ((i=0;i<50;i++)); do
        if jack_lsp >/dev/null 2>&1; then break; fi
        kill -0 "$JACK_PID" 2>/dev/null || { cat "$HOME/logs/jack.log"; exit 1; }
        sleep 0.2
    done
    jack_lsp >/dev/null
    cd "$REPO"
    # Start Matron/Crone first so SuperCollider can connect to Crone's ports.
    export NORNS_NATIVE_READY="$HOME/logs/native-ready"
    rm -f "$NORNS_NATIVE_READY"
    setsid "$WRAPPER" "ws://$CONSOLE_HOST:5555" "$REPO/build/norns/norns" &
    NORNS_PID=$!
    for ((i=0;i<50;i++)); do
        if jack_lsp 2>/dev/null | grep -qx 'crone:output_5'; then break; fi
        kill -0 "$NORNS_PID" 2>/dev/null || exit 1
        sleep 0.2
    done
    jack_lsp | grep -qx 'crone:output_5'
    setsid "$WRAPPER" "ws://$CONSOLE_HOST:5556" sclang -D -i maiden >"$HOME/logs/sclang.log" 2>&1 &
    SC_PID=$!
    if [ -x /data/norns-dev/maiden/maiden-amd64 ]; then
        setsid bash "$HERE/start-maiden.sh" >"$HOME/logs/maiden.log" 2>&1 &
        MAIDEN_PID=$!
    fi
    if [ "${NORNS_NATIVE_TRIAL:-}" = "$REPO" ]; then
        for ((i=0;i<600;i++)); do
            kill -0 "$NORNS_PID" 2>/dev/null || exit 1
            kill -0 "$SC_PID" 2>/dev/null || exit 1
            if [ -s "$NORNS_NATIVE_READY" ] && jack_lsp 2>/dev/null | grep -qx 'SuperCollider:out_1'; then
                touch "$UPDATE_ROOT/trial-ready"
                rm -f "$UPDATE_ROOT/trial-in-progress"
                unset NORNS_NATIVE_TRIAL
                break
            fi
            sleep 0.2
        done
        test -f "$UPDATE_ROOT/trial-ready" || exit 1
    fi
    echo "JACK and SuperCollider logs: $HOME/logs/"
    status=0
    wait "$NORNS_PID" || status=$?
    stop_runtime
    if [ "$status" -ne 75 ]; then exit "$status"; fi
    if [ -f "$UPDATE_ROOT/pending" ]; then
        NEXT=$(cat "$UPDATE_ROOT/pending")
        case "$NEXT" in "$UPDATE_ROOT"/release-*) ;; *) exit 1 ;; esac
        native_release_valid "$NEXT"
        test -L "$HOME/norns"
        rm -f "$UPDATE_ROOT/trial-ready"
        printf '%s\n' "$REPO" > "$UPDATE_ROOT/trial-in-progress.tmp"
        mv -f "$UPDATE_ROOT/trial-in-progress.tmp" "$UPDATE_ROOT/trial-in-progress"
        native_link "$REPO" "$UPDATE_ROOT/previous"
        native_link "$NEXT" "$UPDATE_ROOT/active"
        native_link "$NEXT" "$HOME/norns"
        rm -f "$UPDATE_ROOT/pending"
        # The outer systemd service retains demo ownership across updates.
        cleanup
        rm -f "$UPDATE_ROOT/trial-ready"
        trial_status=0
        NORNS_NATIVE_TRIAL="$NEXT" bash "$NEXT/platform/maschine-plus/start.sh" || trial_status=$?
        if [ -f "$UPDATE_ROOT/trial-ready" ]; then
            rm -f "$UPDATE_ROOT/trial-in-progress"
            exit "$trial_status"
        fi
        echo "Updated runtime failed startup; restoring previous installation"
        native_recover_trial
        exec bash "$REPO/platform/maschine-plus/start.sh"
    fi
    echo "Restarting dedicated Norns runtime"
done
