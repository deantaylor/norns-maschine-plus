# Maschine Plus validation

## Developer image hardware session — 2026-12-28

Reported successful on the existing native installation:

- Offline shell syntax and release-state regression tests.
- Permanent manual-start systemd service, runtime user we, RT priority limit 95 and unlimited memory locking.
- Native reinstall and compilation as we, activation of release-reinstall.28AIap and startup-ready marker.
- All seven runtime processes owned by we.
- SYSTEM restart and sleep.
- NI demo restoration reported working.
- Interrupted activation simulation: launcher restored release-reinstall.28AIap and logged recovery.
- Deliberately failing disposable release: launcher logged failed startup and restored release-reinstall.28AIap; service active afterwards.

## Still required

- Online update fetching and merging a new fork commit.
- Actual newer upstream release merge when available.
- Startup timeout / SuperCollider failure rollback.
- Filesystem durability under unexpected power loss (not established by simulated interruption).
- Full hardware regression after updates.
- Sidecar permissions audit.
- Clean developer image installation and distribution image validation.

These results apply to the existing installation, not a clean-image installation. No internal eMMC or retail firmware modifications are required for these tests.

## Follow-up validation — 2026-12-28

Online fork update passed: commit 26dcdb9a1 activated in release-260819.wNJ4Vv; service active. User reported all ten regression checks passed: Awake audio, SC3 plugin-dependent script, grid input and LEDs, MIDI input/output, panel buttons/encoders/LEDs, display brightness/contrast, both Maiden consoles, script catalogue, tape recording/playback, and Softcut-based script. No matching sidecar/permission/resync errors were reported by the current-boot journal filter. This does not establish that the earlier sidecar issue is conclusively fixed. Online fork update and hardware regression items above are now satisfied for this installation; clean-image installation remains outstanding.
