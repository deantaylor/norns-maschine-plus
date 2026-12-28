#!/bin/bash
set -euo pipefail
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
for script in "$HERE"/*.sh; do
    bash -n "$script"
    if head -n 1 "$script" | grep -qx '#!/bin/sh'; then
        sh -n "$script"
    fi
    echo "Syntax OK: ${script##*/}"
done
bash "$HERE/test-release-state.sh"
python3 -B "$HERE/test-package.py"
echo "Offline validation complete"
