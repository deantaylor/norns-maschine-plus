# Source from the unprivileged runtime launcher.
native_release_valid() {
    local candidate
    candidate=$(readlink -f -- "$1") || return 1
    case "$candidate" in "$UPDATE_ROOT"/release-*) ;; *) return 1 ;; esac
    [ -x "$candidate/build/norns/norns" ] &&
        [ -f "$candidate/platform/maschine-plus/start.sh" ]
}
native_link() {
    local target=$1 link=$2 tmp="$2.new.$$"
    ln -s -- "$target" "$tmp" || return 1
    mv -Tf -- "$tmp" "$link" || { rm -f -- "$tmp"; return 1; }
}
native_recover_trial() {
    [ -f "$UPDATE_ROOT/trial-in-progress" ] || return 0
    local previous
    previous=$(cat "$UPDATE_ROOT/trial-in-progress") || return 1
    if [ ! -f "$UPDATE_ROOT/trial-ready" ]; then
        native_release_valid "$previous" || return 1
        native_link "$previous" "$UPDATE_ROOT/active" || return 1
        native_link "$previous" "$HOME/norns" || return 1
        echo "Recovered previous release after interrupted update"
    fi
    rm -f "$UPDATE_ROOT/trial-in-progress" "$UPDATE_ROOT/pending"
}
