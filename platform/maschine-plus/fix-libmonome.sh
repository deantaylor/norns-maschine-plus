#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
. "$HERE/shared-env.sh"
cd /data/norns-dev/dependency-sources/libmonome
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
p = Path("src/platform/posix.c")
s = p.read_text()
if "#include <poll.h>" not in s:
    s = s.replace("#include <errno.h>", "#include <errno.h>\n#include <poll.h>")
# Disable inherited serial flow control for raw USB serial communication.
old = "nt.c_cc[VMIN]  = 0;"
new = """/* Maschine+ raw serial: no inherited software/hardware flow control. */
\tnt.c_iflag &= ~(IXON | IXOFF | IXANY);
#ifdef CRTSCTS
\tnt.c_cflag &= ~CRTSCTS;
#endif
\tnt.c_cc[VMIN]  = 0;"""
if new not in s:
    assert old in s
    s = s.replace(old, new, 1)
start = s.index("ssize_t monome_platform_write(")
end = s.index("ssize_t monome_platform_read(", start)
s = s[:start] + """ssize_t monome_platform_write(monome_t *monome, const uint8_t *buf, size_t nbyte) {
\tsize_t sent = 0;
\tunsigned int retries = 0;
\twhile (sent < nbyte) {
\t\tssize_t ret = write(monome->fd, buf + sent, nbyte - sent);
\t\tif (ret > 0) {
\t\t\tsent += ret;
\t\t\tcontinue;
\t\t}
\t\tif (ret < 0 && errno == EINTR && retries++ < 10)
\t\t\tcontinue;
\t\tif ((ret == 0 || errno == EAGAIN || errno == EWOULDBLOCK) && retries++ < 10) {
\t\t\tstruct pollfd pfd = {monome->fd, POLLOUT, 0};
\t\t\tint ready = poll(&pfd, 1, 25);
\t\t\tif (ready >= 0 && !(pfd.revents & (POLLERR | POLLHUP | POLLNVAL)))
\t\t\t\tcontinue;
\t\t}
\t\treturn sent ? (ssize_t)sent : -1;
\t}
\treturn (ssize_t)sent;
}

""" + s[end:]
p.write_text(s)
PY
export CFLAGS="-I/data/local/include ${CFLAGS:-}"
export LDFLAGS="-L/data/local/lib -Wl,-rpath,/data/local/lib ${LDFLAGS:-}"
python3 waf configure --prefix=/data/norns-dev/deps
python3 waf build -j"${JOBS:-2}"
python3 waf install
