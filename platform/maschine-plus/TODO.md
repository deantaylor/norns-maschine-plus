# Maschine+ native port TODO

## Immediate integration
- [ ] Fix libmonome opening the detected grid: verify installed source, support Yocto ID_USB_SERIAL_SHORT fallback, establish actual protocol before changing serial mapping.
- [ ] Verify grid LED output and key events.
- [ ] Verify audio playback and recording.
- [ ] Fix early encoder events before Lua callback initialization.
- [ ] Fix launcher stdin handling and verify shutdown.
- [ ] Integrate Maiden and standalone systemd startup.

## Later upstream contributions
- [ ] Submit tested generic Yocto USB serial property fallback to monome/libmonome.
- [ ] Investigate and upstream verified grid descriptor/protocol support if appropriate.
- [ ] Submit portable script selection and USB discovery fixes to monome/norns where appropriate.
