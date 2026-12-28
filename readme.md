# Norns for Maschine+

Native standalone port for the Native Instruments Maschine+ developer USB OS (NativeOS 2.4.0, x86-64). Uses native framebuffer and HID input, ALSA/JACK2 and headless SuperCollider.

The existing installation has passed hardware regression, online updates, restart, sleep and rollback tests. See [validation results](platform/maschine-plus/VALIDATION.md). The consolidated clean-image installer still requires validation.

## Recommended installation: SSH

There is no application launcher or published precompiled package yet. The current installation route is SSH and a native source build.

1. Prepare and boot the official NI developer USB image using NI's instructions. Do not use the stock retail OS for this procedure.
2. Connect Maschine+ to your computer via USB networking. From a terminal, connect as root:

   ```sh
   ssh root@maschine-plus.local
   ```

   If hostname discovery fails, try 192.168.99.1 on macOS/Linux or 192.168.199.1 on Windows with the NI USB network connection.
3. On a clean developer USB installation, run:

   ```sh
   mkdir -p /data/norns-dev
   git clone --branch maschine-plus-native --single-branch https://github.com/deantaylor/norns-maschine-plus.git /data/norns-dev/norns-maschine-plus
   cd /data/norns-dev/norns-maschine-plus
   bash platform/maschine-plus/install.sh
   ```

   This builds dependencies, Maiden and Norns on the device. It needs internet access, build tools supplied by the developer environment and sufficient free space on /data. The installer refuses to overwrite an existing active installation. Clean-image execution is not yet verified; report errors rather than modifying system permissions or installing Debian packages.
4. Norns starts automatically after successful installation. For subsequent sessions, start it manually:

   ```sh
   systemctl start norns-native
   ```

   Open Maiden at http://maschine-plus.local:8080 from your computer. Use a trusted network: the consoles allow code execution as the runtime user.

## Operation over SSH

```sh
systemctl start norns-native
systemctl stop norns-native
systemctl restart norns-native
systemctl status norns-native --no-pager
journalctl -u norns-native -n 60 --no-pager
```

SYSTEM > SLEEP stops Norns without powering off Maschine+. The service temporarily suspends the NI demo and display console and restores them on exit if previously active. Norns starts once after installation, but does not start automatically at boot.

To inspect installed services and USB files:

```sh
systemctl list-unit-files --type=service --no-pager
ls -lah /data
```

To check the Norns installation:

```sh
bash /home/we/norns/platform/maschine-plus/check-installation.sh
```

Use SYSTEM > UPDATE for native application updates. Do not run Git operations on the runtime-owned release as root. Privileged systemd service changes require a separate administrator installation from a trusted source.

## Distribution roadmap

A downloadable precompiled package and separate application launcher are planned, not currently available. See [package design](platform/maschine-plus/PACKAGE.md). No modifications to internal eMMC, bootloader or retail firmware are required.

## Upstream documentation

# norns
_changes. travels. is open to possibilities._

**norns is primarily intended to run on a pi-based sound computer designed by [monome](https://monome.org/norns).**

norns is many sound instruments. it connects to grids, MIDI, and other objects. norns lets you define its behavior with scripts and DSP.

## quick reference

```
git clone https://github.com/monome/norns.git
cd norns
git submodule update --init --recursive
./waf configure --release
./waf build --release
```

(NB: the `--release` flag creates builds specifically for armv8/cortex-a53 instruction set, meaning optimized for rpi3 and compatible with rpi4. It also enables aggressive compiler optimizations. Omit flag if you need debug symbols or to build for a different architecture. It does need to supplied to both configuration and build steps.)

## documentation
- [user docs](https://monome.org/docs/norns)
- [API docs](https://monome.org/docs/norns/api)
- [building and execution](readme-setup.md)
- [discussion and help](https://llllllll.co)

## related
### supporting repositories
- [maiden](https://github.com/monome/maiden/) | editing interface
- [softcut](https://github.com/monome/softcut-lib) | sample-cutting editor part of `matron`

### tools
- [norns disk image](https://github.com/monome/norns-image) | raspbian-based disk image
- [monome linux kernel](https://github.com/monome/linux/) | custom, monome-flavored linux kernel
- [DIY shield instructions](https://github.com/monome/norns-shield) | the DIY open-source hardware variant


## contributing

this codebase was written by humans and we intend to keep it maintainable and understandable by humans.

see [CONTRIBUTING](https://github.com/monome/norns/blob/main/CONTRIBUTING.md)


## acknowledgments

`matron` (control system) and `crone` (audio system) were created by [@catfact](https://github.com/catfact). `maiden` (editor) was created by [@ngwese](https://github.com/ngwese). Each grew with contributions from [@artfwo](https://github.com/artfwo), [@antonhornquist](https://github.com/antonhornquist), [@simonvanderveldt](https://github.com/simonvanderveldt),[@ranch-verdin](https://github.com/ranch-verdin), [@pq](https://github.com/pq), [@markwheeler](https://github.com/markwheeler), [@csboling](https://github.com/csboling), [@dewb](https://github.com/Dewb), [@tlubke](https://github.com/tlubke), [@colinmcardell](https://github.com/colinmcardell) and many others.

norns was initiated, designed, and variously coded by [@tehn](https://github.com/tehn) (monome).
