#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$HERE/shared-env.sh"
cd /data/norns-dev/dependency-sources/libmonome
# Restore only the serial I/O file changed by the experimental write patch.
# Keep the USB identity and protocol mapping fixes intact.
git restore --source=v1.4.11 -- src/platform/posix.c
python3 - <<'PY'
from pathlib import Path
p = Path("src/platform/linux_libudev.c")
s = p.read_text()
old = 'serial = udev_device_get_property_value(d, "ID_SERIAL_SHORT");'
new = old + '\n\tif (!serial)\n\t\tserial = udev_device_get_property_value(d, "ID_USB_SERIAL_SHORT");'
if new not in s:
    assert old in s, "Unexpected libmonome source"
    p.write_text(s.replace(old, new, 1))
p = Path("src/libmonome.c")
s = p.read_text()
old = 'int serialnum;'
new = old + '''
    /* Experimental support for grid firmware reporting the literal serial
       "monome". mext queries the device for its actual dimensions. */
    static monome_devmap_t generic_grid = {
        "monome", "mext", {0, 0}, "monome grid", NO_QUIRKS
    };
    if (strcmp(serial, "monome") == 0)
        return &generic_grid;
'''
# Upgrade the earlier patch in place as well as supporting clean sources.
previous = new
new = new.replace('    if (strcmp(serial, "monome") == 0)\n        return &generic_grid;', '\tif (strcmp(serial, "monome") == 0) {\n\t\treturn &generic_grid;\n\t}')
if new not in s:
    if previous in s:
        p.write_text(s.replace(previous, new, 1))
    else:
        assert old in s, "Unexpected libmonome source"
        p.write_text(s.replace(old, new, 1))
PY
export CFLAGS="-I/data/local/include ${CFLAGS:-}"
export LDFLAGS="-L/data/local/lib -Wl,-rpath,/data/local/lib ${LDFLAGS:-}"
python3 waf configure --prefix=/data/norns-dev/deps
python3 waf build -j"${JOBS:-2}"
python3 waf install
