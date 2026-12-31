"""Exercise local JS rebuilds without downloading Node or running npm."""

import importlib.util
from pathlib import Path
import sys
import subprocess
import tarfile
import tempfile
import unittest
from unittest.mock import patch

NATIVE = Path(__file__).resolve().parents[2] / "runtime/native"
spec = importlib.util.spec_from_file_location("native_build", NATIVE / "build.py")
build = importlib.util.module_from_spec(spec)
with patch.object(sys, "path", [str(NATIVE), *sys.path]):
    spec.loader.exec_module(build)


class NativeRuntimeTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        root = Path(tmp.name)
        self.modules = root / "npm-locked/node_modules"
        self.assets = root / "assets"
        self.assets.mkdir()
        self.overlay = root / "local"
        self.entry = Path("@deepseek-ai/dsh-agent/lib/index.js")
        for rel in (self.entry, Path("node-addon-require-builtin/lib/index.js")):
            file = self.modules / rel
            file.parent.mkdir(parents=True)
            file.write_text("original")
        (self.overlay / self.entry.parent).mkdir(parents=True)
        self.enterContext(patch.object(build, "CACHE", root))
        self.enterContext(patch.object(build, "android_modules"))

    def layer(self, name, overlay=None):
        return build.layer(name, self.modules, self.assets, overlay)

    def test_only_changed_js_is_rebuilt(self):
        deps = self.layer("deps")
        original = self.layer("dsh")
        (self.overlay / self.entry).write_text("edited")
        with patch.object(build, "layer_files", side_effect=AssertionError("scanned locked tree")):
            self.assertEqual(deps, self.layer("deps", self.overlay))
            self.assertEqual(original, self.layer("dsh"))
        changed = self.layer("dsh", self.overlay)
        self.assertNotEqual(changed["sha256"], original["sha256"])
        with tarfile.open(self.assets / "dsh.tgz") as archive:
            self.assertEqual(archive.extractfile("node_modules/" + str(self.entry)).read(), b"edited")
        self.assertEqual((self.modules / self.entry).read_text(), "original")
        self.assertEqual(original, self.layer("dsh"))

    def test_modified_archive_is_repaired(self):
        original = self.layer("deps")
        (self.assets.parent / "deps.tgz").write_bytes(b"partial")
        self.assertEqual(original, self.layer("deps"))
        self.assertEqual(build.sha(self.assets.parent / "deps.tgz"), original["sha256"])

    def test_install_estimate_counts_small_files_and_shared_directories(self):
        root = self.assets / "stage"
        (root / "module").mkdir(parents=True)
        (root / "module/one.js").write_bytes(b"x")
        (root / "module/two.js").write_bytes(b"x" * 4097)
        archive = build.write_archive(root, self.assets / "test.tgz")
        self.assertEqual(archive["uncompressedBytes"], 4098)
        # Three data blocks, two file inodes, one directory with its inode.
        self.assertEqual(archive["installBytes"], 7 * 4096)

    def test_overlay_rejects_symlinks_and_empty_input(self):
        with self.assertRaisesRegex(ValueError, "No runtime files"):
            self.layer("dsh", self.overlay)
        (self.overlay / self.entry).symlink_to(self.modules / self.entry)
        with self.assertRaisesRegex(ValueError, "symlink"):
            self.layer("dsh", self.overlay)


class NativeBundleTest(unittest.TestCase):
    def test_packaged_dsh_layers(self):
        root = NATIVE.parent / "out-native"
        assets = root / "arm64-v8a/assets/runtime/manifest.json"
        if not assets.is_file():
            assets = next(root.glob("*/assets/runtime/manifest.json"), None)
        if not assets:
            self.skipTest("Build a native runtime to test the shipped DSH modules")
        with tempfile.TemporaryDirectory() as tmp:
            for name, dest in (("deps", "opt"), ("dsh", "opt/dsh")):
                with tarfile.open(assets.parent / f"{name}.tgz") as archive:
                    archive.extractall(Path(tmp) / dest, filter="data")
            wasm = Path(tmp) / "opt/node_modules/@img/sharp-wasm32"
            for name in ("index.cjs", "LICENSE", "README.md", "versions.json"):
                self.assertTrue((wasm / name).is_file(), name)
            self.assertTrue(any((wasm / "lib").glob("*.wasm")))
            dsh = Path(tmp) / "opt/dsh"
            scope = dsh / "node_modules/@deepseek-ai"
            for name in ("dsh-web-frontend/dist/index.html", "dsh-client-ui-session/lib/client.js",
                         "dsh-client-ui-settings/lib/client.js"):
                with self.subTest(asset=name):
                    self.assertGreater((scope / name).stat().st_size, 0)
            policy = (dsh / "android.patch.yml").read_text()
            for row in ("modules", "plugin-manager"):
                self.assertNotIn(f"- id: {row}\n  disabled: true", policy)
            for name in ("test_native_model_listing.mjs", "test_native_session_paths.mjs",
                         "test_native_phone.mjs"):
                with self.subTest(script=name):
                    script = Path(__file__).with_name(name)
                    subprocess.run(["node", "--expose-internals", script, tmp], check=True)
            for name in ("test_automatic_memory_context.mjs", "test_context_optimization.mjs"):
                with self.subTest(script=name):
                    script = Path(__file__).with_name(name)
                    subprocess.run(["node", "--expose-internals", script, dsh], check=True)


if __name__ == "__main__":
    unittest.main()
