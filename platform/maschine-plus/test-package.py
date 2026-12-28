#!/usr/bin/env python3
import importlib.util
import io
import json
from pathlib import Path
import tarfile
import tempfile
import unittest

spec = importlib.util.spec_from_file_location("validator", Path(__file__).with_name("validate-package.py"))
validator = importlib.util.module_from_spec(spec)
spec.loader.exec_module(validator)

class PackageTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.path = Path(self.temp.name) / "test.tar.gz"

    def make(self, extra=None, manifest=None):
        with tarfile.open(self.path, "w:gz") as archive:
            files = ["release/build/norns/norns", "release/build/ws-wrapper/ws-wrapper",
                     "deps/bin/jackd", "deps/bin/scsynth", "maiden/maiden-amd64",
                     "maiden/maiden/app/build/index.html"]
            data = {"id":"norns","architecture":"x86_64","schema_version":1}
            for name, body in [("application.json", json.dumps(data if manifest is None else manifest).encode())] + [(p,b"test") for p in files]:
                info = tarfile.TarInfo("norns/" + name)
                info.size = len(body)
                archive.addfile(info, io.BytesIO(body))
            if extra:
                archive.addfile(extra)

    def test_valid(self):
        self.make()
        self.assertEqual(validator.validate(self.path)[1], 7)

    def reject(self, name, kind=tarfile.REGTYPE, target="", mode=0o644):
        info = tarfile.TarInfo(name)
        info.type, info.linkname, info.mode = kind, target, mode
        self.make(info)
        with self.assertRaises(ValueError):
            validator.validate(self.path)

    def test_traversal(self):
        self.reject("norns/../escape")

    def test_absolute(self):
        self.reject("/norns/escape")

    def test_duplicate(self):
        self.reject("norns/application.json")

    def test_symlink_escape(self):
        self.reject("norns/link", tarfile.SYMTYPE, "../../escape")

    def test_symlink_ancestor(self):
        self.reject("norns/release", tarfile.SYMTYPE, "deps")

    def test_special_file(self):
        self.reject("norns/device", tarfile.CHRTYPE)

    def test_setuid(self):
        self.reject("norns/privileged", mode=0o4755)

    def test_wrong_manifest(self):
        self.make(manifest={"id":"other","architecture":"x86_64","schema_version":1})
        with self.assertRaises(ValueError):
            validator.validate(self.path)

if __name__ == "__main__":
    unittest.main()
