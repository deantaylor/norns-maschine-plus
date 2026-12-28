#!/usr/bin/env python3
"""Structural validation only; this does not authenticate a release."""
import argparse
import json
import posixpath
import tarfile

def validate(path):
    entries = {}
    total = 0
    with tarfile.open(path, "r:gz") as archive:
        for member in archive:
            name = member.name.rstrip("/")
            parts = name.split("/")
            if not parts or parts[0] != "norns" or any(p in ("", ".", "..") for p in parts):
                raise ValueError("Invalid archive path: " + name)
            if name in entries:
                raise ValueError("Duplicate archive path: " + name)
            if not (member.isfile() or member.isdir() or member.issym()):
                raise ValueError("Unsupported archive entry: " + name)
            if member.mode & 0o6000:
                raise ValueError("Privileged mode bits: " + name)
            if member.issym():
                target = member.linkname
                resolved = posixpath.normpath(posixpath.join(posixpath.dirname(name), target))
                if target.startswith("/") or not resolved.startswith("norns/"):
                    raise ValueError("Escaping or absolute symlink: " + name)
            total += member.size
            if total > 8 * 1024**3 or len(entries) >= 250000:
                raise ValueError("Archive exceeds limits")
            entries[name] = member
        for name in entries:
            parent = posixpath.dirname(name)
            while parent:
                if parent in entries and not entries[parent].isdir():
                    raise ValueError("Non-directory archive ancestor: " + parent)
                parent = posixpath.dirname(parent)
        required = ("application.json", "release/build/norns/norns",
                    "release/build/ws-wrapper/ws-wrapper", "deps/bin/jackd",
                    "deps/bin/scsynth", "maiden/maiden-amd64",
                    "maiden/maiden/app/build/index.html")
        for item in required:
            member = entries.get("norns/" + item)
            if member is None or not member.isfile():
                raise ValueError("Missing regular file: " + item)
        manifest = entries["norns/application.json"]
        if manifest.size > 65536:
            raise ValueError("Manifest too large")
        data = json.load(archive.extractfile(manifest))
        if not isinstance(data, dict) or data.get("id") != "norns" or data.get("architecture") != "x86_64" or data.get("schema_version") != 1:
            raise ValueError("Unsupported application manifest")
    return total, len(entries)

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive")
    args = parser.parse_args()
    try:
        size, count = validate(args.archive)
    except (OSError, ValueError, tarfile.TarError) as exc:
        parser.exit(1, "Invalid package: " + str(exc) + "\n")
    print("Package structure valid: %d entries, %d bytes" % (count, size))
