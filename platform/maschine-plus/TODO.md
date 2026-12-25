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
