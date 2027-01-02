"""Exercise local rebuilds and packaged modules without downloading Node or running npm."""

import argparse
import hashlib
import importlib.util
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
import tempfile
import unittest
import zipfile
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

    def test_office_is_optional_and_limited_to_portable_modules(self):
        kit = Path("@deepseek-ai/libreoffice-kit")
        worker = kit / "lib/worker.js"
        data = Path("@deepseek-ai/libreoffice-kit-wasm/assets/dsoffice.data")
        notices = Path("@deepseek-ai/libreoffice-kit-wasm/sources/docs/ui-resources.md")
        for rel in (worker, data, notices, kit / "frame-forwarding/electron/index.js"):
            path = self.modules / rel
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(b"fixture")
        def shipped():
            with tarfile.open(self.assets / "dsh.tgz") as tar:
                return {name for name in tar.getnames() if "libreoffice-kit" in name}
        original = self.layer("dsh")
        self.assertEqual(shipped(), {"node_modules/" + path.as_posix() for path in (worker, data, notices)})
        slim = build.layer("dsh", self.modules, self.assets, None, office=False)
        self.assertNotEqual(original["sha256"], slim["sha256"])
        self.assertEqual(shipped(), set())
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

    @unittest.skipUnless(sys.platform == "linux", "The APK command launcher uses the Linux auxiliary vector")
    def test_apk_command_aliases(self):
        root = self.assets.parent / "中文 workspace"
        libs = root / "apk"
        libs.mkdir(parents=True)
        subprocess.run(["cc", "-Wall", "-Werror", NATIVE / "command.c", "-o", libs / "libdshcmd.so"], check=True)
        for name, program in (("bash", "bash"), ("node", "node"), ("python", sys.executable),
                              ("git", "git"), ("gitremote", "git")):
            (libs / f"libdsh{name}.so").symlink_to(shutil.which(program))

        tools = root / "tmp/dsh-tools"
        bin_dir = tools / "bin"
        bin_dir.mkdir(parents=True)
        (bin_dir / "bash").write_text("old shell wrapper")
        (bin_dir / "pip").symlink_to("/previous/apk/libdshcmd.so")
        entry = self.modules / "@dsh-go/tools/tools.mjs"
        entry.parent.mkdir(parents=True)
        shutil.copyfile(NATIVE / "tools.mjs", entry)
        (entry.parent / "python.json").write_text('{"extensions": [], "pip": "pip.whl"}')
        pnpm = self.modules / "pnpm/bin/pnpm.mjs"
        pnpm.parent.mkdir(parents=True)
        pnpm.write_text("console.log(JSON.stringify(process.argv.slice(2)))")
        office = self.modules.parent / "dsh/node_modules/@deepseek-ai/libreoffice-kit/lib/cli.js"
        office.parent.mkdir(parents=True)
        office.write_text("console.log(JSON.stringify([process.env.XDG_DATA_DIRS, ...process.argv.slice(2)]))")
        (root / "pip.py").write_text("import json, sys; print(json.dumps(sys.argv[1:]))")

        def refresh():
            subprocess.run([shutil.which("node"), "--input-type=module", "-e",
                            "process.execPath = process.argv[1]; await import(process.argv[2])",
                            libs / "libdshnode.so", entry.as_uri()], env={"DSH_GO_RUNTIME_ROOT": str(root)}, check=True)

        refresh()
        for alias in bin_dir.iterdir():
            self.assertTrue(alias.is_symlink(), alias.name)
            self.assertEqual(alias.readlink().parent, libs)
        # Subprocesses have no DSH_* environment and can launch by bare name from a different cwd.
        args = ["中文 text", "", "$HOME", "a;b", "-v"]
        for command, prefix in [("pip", []), ("pip3", []), ("pnpm", ["--config.package-import-method=copy"]),
                                ("dsoffice", ["/system"])]:
            with self.subTest(command=command):
                stdout = subprocess.check_output([command, *args], cwd=self.assets,
                                                 env={"PATH": str(bin_dir), "PYTHONPATH": str(root)})
                self.assertEqual(json.loads(stdout), prefix + args)
        office.unlink()
        refresh()
        self.assertFalse((bin_dir / "dsoffice").is_symlink())
        self.assertFalse((tools / "commands/office.js").is_symlink())

    def test_overlay_rejects_symlinks_and_empty_input(self):
        with self.assertRaisesRegex(ValueError, "No runtime files"):
            self.layer("dsh", self.overlay)
        (self.overlay / self.entry).symlink_to(self.modules / self.entry)
        with self.assertRaisesRegex(ValueError, "symlink"):
            self.layer("dsh", self.overlay)


class NativeBundleTest(unittest.TestCase):
    apk_path = None

    def packaged_files(self):
        if self.apk_path is not None:
            apk = zipfile.Path(self.enterContext(zipfile.ZipFile(self.apk_path)))
            return apk / "assets/runtime/manifest.json", apk / "assets/phone/skills.mjs"
        root = NATIVE.parent / "out-native"
        manifest = root / "arm64-v8a/assets/runtime/manifest.json"
        if not manifest.is_file():
            manifest = next(root.glob("*/assets/runtime/manifest.json"), None)
        if not manifest:
            self.skipTest("Build a native runtime or supply a trusted APK with --apk")
        return manifest, NATIVE.parents[1] / "src/flutter/android/app/src/main/assets/phone/skills.mjs"

    def run_phone_chat(self, root):
        # The APK loads libdshfs.so. Build the same file-locking code for the
        # host Node in the temporary extraction so the test uses real sessions.
        if sys.platform != "linux":
            self.skipTest("The host chat fixture needs Linux or the ARM64 device test")
        executable, arch, libc = json.loads(subprocess.check_output([
            "node", "-p", "JSON.stringify([process.execPath, process.arch, "
            "process.report.getReport().header.glibcVersionRuntime ? 'glibc' : 'musl'])",
        ]))
        headers = Path(executable).parents[1] / "include/node"
        addon = root / "opt/dsh/node_modules/@deepseek-ai" / f"node-addon-system-linux-{arch}"
        binary = addon / "bin" / libc / "system.node"
        binary.parent.mkdir(parents=True)
        (addon / "package.json").write_text("{}")
        subprocess.run(["cc", "-shared", "-fPIC", "-I", headers, NATIVE / "files.c", "-o", binary], check=True)
        script = Path(__file__).with_name("test_native_device.mjs")
        subprocess.run([executable, "--expose-internals", script, "--phone-chat", root], check=True)

    def test_packaged_dsh_layers(self):
        manifest, skills = self.packaged_files()
        office = json.loads(manifest.read_text())["layers"]["dsh"].get("officeKit", False)
        with tempfile.TemporaryDirectory() as tmp:
            for name, dest in (("deps", "opt"), ("dsh", "opt/dsh")):
                with (
                    (manifest.parent / f"{name}.tgz").open("rb") as source,
                    tarfile.open(fileobj=source, mode="r|gz") as archive,
                ):
                    archive.extractall(Path(tmp) / dest, filter="data")
            wasm = Path(tmp) / "opt/node_modules/@img/sharp-wasm32"
            for name in ("index.cjs", "LICENSE", "README.md", "versions.json"):
                self.assertTrue((wasm / name).is_file(), name)
            self.assertTrue(any((wasm / "lib").glob("*.wasm")))
            dsh = Path(tmp) / "opt/dsh"
            scope = dsh / "node_modules/@deepseek-ai"
            shipped = json.loads((scope / "dsh/package.json").read_text())["dependencies"]
            self.assertIn("@deepseek-ai/dsh-experimental-plugin-market-bundle", shipped)
            self.assertNotIn("@deepseek-ai/dsh-experimental-voice-input-bundle", shipped)
            for package in shipped:
                if package.startswith("@deepseek-ai/"):
                    self.assertTrue((dsh / "node_modules" / package / "package.json").is_file(), package)
            for name in ("dsh-web-frontend/dist/index.html", "dsh-client-ui-session/lib/client.js",
                         "dsh-client-ui-settings/lib/client.js", "dsh-experimental-plugin-market-bundle/cordis.patch.yml",
                         "dsh-plugin-market/lib/index.js", "dsh-client-ui-plugin-market/lib/client.js"):
                with self.subTest(asset=name):
                    self.assertGreater((scope / name).stat().st_size, 0)
            manager = scope / "dsh-client-ui-plugin-manager/lib/client.js"
            self.assertIn("window.__dshAndroidPlugins", manager.read_text())
            subprocess.run(["node", "--check", manager], check=True)
            subprocess.run(["node", "--test", Path(__file__).with_name("test_native_plugin_web.mjs")], check=True)
            engine = scope / "libreoffice-kit-wasm"
            self.assertEqual(engine.is_dir(), office)
            self.assertEqual((scope / "libreoffice-kit/lib/cli.js").is_file(), office)
            if office:
                for rel, expected in json.loads((engine / "prebuilds.json").read_text())["files"].items():
                    with self.subTest(office=rel), (engine / rel).open("rb") as source:
                        self.assertEqual(hashlib.file_digest(source, "sha256").hexdigest(), expected)
                self.assertFalse((scope / "libreoffice-kit/frame-forwarding").exists())
            policy = (dsh / "android.patch.yml").read_text()
            for row in ("modules", "plugin-manager"):
                self.assertNotIn(f"- id: {row}\n  disabled: true", policy)
            # PhoneGuest installs this Android asset next to the unpacked runtime.
            phone = Path(tmp) / "opt/dsh-app/phone"
            phone.mkdir(parents=True)
            (phone / "skills.mjs").write_bytes(skills.read_bytes())
            for name in ("test_native_model_listing.mjs", "test_native_session_paths.mjs",
                         "test_native_phone.mjs", "test_native_phone_transport.mjs"):
                with self.subTest(script=name):
                    script = Path(__file__).with_name(name)
                    subprocess.run(["node", "--expose-internals", script, tmp], check=True)
            with self.subTest(script="test_native_device.mjs --phone-chat"):
                self.run_phone_chat(Path(tmp))
            for name in ("test_automatic_memory_context.mjs", "test_context_optimization.mjs"):
                with self.subTest(script=name):
                    script = Path(__file__).with_name(name)
                    subprocess.run(["node", "--expose-internals", script, dsh], check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(add_help=False)
    parser.add_argument("--apk", type=Path, help="Run packaged module tests against a trusted local APK")
    options, remaining = parser.parse_known_args()
    NativeBundleTest.apk_path = options.apk
    unittest.main(argv=[sys.argv[0], *remaining])
