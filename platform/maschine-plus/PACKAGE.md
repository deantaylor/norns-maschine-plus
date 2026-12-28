# Native application package v1 (draft)

End users download a release archive and place it in the application inbox on the developer USB. No source compilation or SSH is required in the intended workflow. Norns never starts automatically.

## Archive contract

The archive has one top-level directory, norns, containing application.json, release/, deps/ and maiden/. The launcher reads the manifest as data, not shell code. The current manifest describes the source installer; the binary package installer is a separate trusted launcher capability.

## Installation contract

- Target the supported x86_64 NI developer image only.
- Verify package provenance against a trusted release digest or signature before privileged installation. A checksum supplied alongside an untrusted archive is not authentication.
- Inspect archive entries before extraction: reject absolute paths, traversal, special files, escaping links, duplicate paths and excessive expanded size. Extract as an unprivileged user into a private staging directory.
- Never run package-supplied scripts or install package-supplied systemd units as root. The trusted launcher installation provides the fixed service template and privileged lifecycle policy.
- Keep shared dependencies root-owned; install runtime release files as we. Preserve /home/we/dust and existing user data.
- Use the existing tested runtime paths for v1: /data/norns-dev/deps, /data/local, /data/norns-dev/maiden, /data/norns-dev/native-updates and /home/we/norns.
- Refuse collisions with unrelated directories, symlinks or existing installations. Do not silently replace an existing release; use the native updater.
- Validate the staged executable and libraries as we, then publish the active release. Never enable Norns at boot.
- Keep installation state recoverable and report errors in the launcher UI.

## Release audit before publication

The current archive builder is a prototype. Audit Git metadata (credentials, hooks, local configuration), embedded absolute paths, dependency licenses and corresponding source obligations, archive size, native library compatibility and reproducibility. Include only audited files. Do not publish the current prototype archive as a trusted release.

## Status

The native runtime is hardware verified. The binary package installer and trusted launcher integration are not yet implemented. The source installer remains a developer-only path.
