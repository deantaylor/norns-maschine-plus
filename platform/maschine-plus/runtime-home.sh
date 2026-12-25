# Source from Maschine Plus launchers.
runtime_home=/data/norns-runtime
mkdir -p "$runtime_home"
if [ -L /home/we ]; then
    [ "$(readlink -f /home/we)" = "$runtime_home" ] || { echo "Refusing unrelated /home/we symlink" >&2; exit 1; }
elif [ -e /home/we ]; then
    echo "Refusing to overwrite existing /home/we" >&2
    exit 1
else
    mkdir -p /home
    ln -s "$runtime_home" /home/we
fi
export HOME=/home/we
