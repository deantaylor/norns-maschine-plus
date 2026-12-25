# Maschine+ native port TODO

## Immediate integration
- [x] Open detected grid using Yocto serial fallback and mext mapping; standalone LED test passed.
- [x] Diagnose saved virtual grid port assignment; manual assignment confirmed working.
- [ ] Verify automatic grid assignment fix on fresh startup.
- [ ] Investigate initial serial EAGAIN warnings without global OS changes.
- [x] Verify grid LED output and key events (awake).
- [x] Verify audible synthesis and sequencing (awake, PolyPerc).
- [ ] Verify audio input, sample playback and recording.
- [ ] Fix early encoder events before Lua callback initialization.
- [ ] Fix launcher stdin handling and verify shutdown.
- [ ] Integrate Maiden and standalone systemd startup.

## Later upstream contributions
- [ ] Submit tested generic Yocto USB serial property fallback to monome/libmonome.
- [ ] Investigate and upstream verified grid descriptor/protocol support if appropriate.
- [ ] Submit portable script selection and USB discovery fixes to monome/norns where appropriate.


## Definition of finished

The port is not finished until another user can install it on a clean supported Maschine+ developer image using only the repository's documented installation procedure, without relying on development conversation history or undocumented manual steps.

Acceptance criteria:
- A reproducible native installer checks hardware and OS compatibility, installs all applicable upstream dependencies (including matching sc3-plugins), builds Norns and Maiden, integrates WebSocket consoles, and configures runtime paths, grid support and updates.
- Installation is resumable and validates the resulting runtime; a clean-image installation is tested end to end.
- Original Norns functionality and upstream installation scripts are preserved; Maschine+-specific adaptations are maintained separately and reviewed against upstream changes.
- Dependencies remain in the dedicated prefix; no unnecessary changes to NativeOS, USB recognition, firmware or bootloader. Norns does not automatically start at boot.
- Document launch, shutdown, update, rollback and recovery procedures, and verify audio, scripts, MIDI/grid, display, controls and Maiden.

## Future launcher integration

- [ ] Remove automatic stopping and restoration of `ni-maschine-plus-demo` from the Norns systemd service when the separate application launcher takes responsibility for application lifecycle and hardware ownership. Keep the current behavior until that integration is ready.
