#!/usr/bin/env python3
"""Build the container-free Android runtime. Only npm inputs depend on the lock file."""

import argparse
import gzip
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tarfile
import tempfile

from android_tools import build_pty, build_tools
from node_build import HERE, RUNTIME, SPEC, TARGETS, CACHE, build, metadata, sha


def npm_tree(offline):
    files = [HERE / name for name in ("package.json", "package-lock.json")]
    key = hashlib.sha256("".join(map(sha, files)).encode()).hexdigest()
    dest = CACHE / f"npm-{key}"
    if not dest.exists():
        with tempfile.TemporaryDirectory(dir=CACHE) as tmp:
            source = Path(tmp) / "source"
            source.mkdir()
            for path in files:
                shutil.copyfile(path, source / path.name)
            subprocess.run(["npm", "ci", "--omit=optional", "--ignore-scripts",
                            "--no-audit", "--no-fund", "--offline" if offline else "--prefer-offline"],
                           cwd=source, check=True)
            source.rename(dest)
    else:
        print("Reusing locked npm dependencies")
    return dest / "node_modules"


def replace_once(path, old, new):
    text = path.read_text()
    if text.count(old) != 1:
        raise ValueError(f"Upstream changed: {path.name} no longer matches the expected input")
    path.write_text(text.replace(old, new))


def patch_graphemes(scope):
    # The bundled small-ICU Node exposes Intl.Segmenter but crashes in native
    # code on .segment(). Use the JS adapter only for DSH's grapheme callers.
    for name in ("dsh-llm-deepseek/lib/index.js", "dsh-api-terminal-controller/lib/index.js",
                 "dsh-api-terminal-controller/lib/types/screen.js"):
        path = scope / name
        replace_once(path, "new Intl.Segmenter(", "new AndroidGraphemeSegmenter(")
        path.write_text('import { Segmenter as AndroidGraphemeSegmenter } from "unicode-segmenter/intl-adapter";\n'
                        + path.read_text())


def android_modules(root):
    for patch in SPEC["requiredPatches"]:
        subprocess.run(["git", "apply", "--exclude=*/src/*", RUNTIME / "patches" / patch],
                       cwd=root, check=True, env={**os.environ, "GIT_CEILING_DIRECTORIES": str(CACHE)})
    scope = root / "node_modules/@deepseek-ai"
    # listBundles reads the launcher's dependencies as the list of shipped
    # packages. Filter only that copy, leaving user profiles and npm inputs intact.
    launcher = scope / "dsh/package.json"
    package = json.loads(launcher.read_text())
    package["dependencies"] = {
        name: version for name, version in package["dependencies"].items()
        if not name.startswith("@deepseek-ai/") or include(Path(name) / "package.json", True)
    }
    launcher.write_text(json.dumps(package, ensure_ascii=False, indent=2) + "\n")
    patch_graphemes(scope)
    # Use the manager's registered package names, tabs and React slot renderer.
    page = (HERE / "plugin_page.js").read_text()
    replace_once(scope / "dsh-client-ui-plugin-manager/lib/client.js", "},PluginManagerPage);",
                 "},(" + page + ")(ctx,instance,configLedger,tabLedgerSource(ctx),react,PluginManagerPage));")
    # Android packages native code in nativeLibraryDir. Never search for a Linux addon.
    replace_once(scope / "node-addon-system/lib/flock.js", "    const { platform, arch } = process;",
                 """    if (process.platform === 'android') {
        const addon = { exports: {} };
        process.dlopen(addon, join(dirname(process.execPath), 'libdshfs.so'));
        return binding = addon.exports;
    }
    const { platform, arch } = process;""")
    with (scope / "node-addon-system/lib/flock.js").open("a") as f:
        f.write("\n" + (HERE / "publish.mjs").read_text())
    for package, changes in {
        "dsh-session-persistence-jsonl": [
            ("await link(tmp, finalPath)", "publishExclusive(tmp, finalPath)"),
            ("await internals.fs.link(staged, currentPath)", "publishExclusive(staged, currentPath)"),
            ('if (published && internals.platform === "win32")', 'if (published)'),
        ],
        "dsh-fs-local": [
            ("tempDirName: stagingDirectoryName,", "linkFile: publishExclusive, tempDirName: stagingDirectoryName,"),
        ],
        "dsh-attachment-local": [
            # Activation already syncs the app-private runtime root. Android apps cannot open
            # system-owned ancestors for directory fsync. Keep syncing every level below root.
            ("await ensureDurableDirectory(home, parse(home).root);",
             """const runtime = process.env.DSH_GO_RUNTIME_ROOT;
        const boundary = runtime && home.startsWith(resolve(runtime) + "/")
            ? resolve(runtime) : parse(home).root;
        await ensureDurableDirectory(home, boundary);"""),
            ("await link(source, target)", "await publishAlias(source, target)"),
            ("await link(staged.path, target)", "publishExclusive(staged.path, target)"),
            ("await unlink(staged.path)", "await rm(staged.path, { force: true })"),
        ],
    }.items():
        path = scope / package / "lib/index.js"
        for old, new in changes:
            replace_once(path, old, new)
        path.write_text('import { publishExclusive, publishAlias } from "@deepseek-ai/node-addon-system/flock";\n'
                        + path.read_text())
    runner, = (scope / "dsh-subprocess-local/lib").glob("runner-launch-*.js")
    replace_once(runner, 'if (platform === "linux") return new LinuxProcessInspector(arch, internals);',
                 'if (platform === "linux" || platform === "android") return new LinuxProcessInspector(arch, internals);')
    replace_once(scope / "dsh-terminal-bash/lib/index.js", 'const DEFAULT_BASH_SHELL = "/bin/bash";',
                 'const DEFAULT_BASH_SHELL = process.env.SHELL ?? "bash";')
    for preset in ("standard", "cordis", "ptc"):
        path = scope / f"dsh-web-app/presets/{preset}.patch.yml"
        replace_once(path, "name: '@deepseek-ai/dsh-tool-bash'\n            disabled: !!js process.platform === 'win32'",
                     "name: '@deepseek-ai/dsh-tool-bash'\n            disabled: !!js process.env.DSH_APP_SAFE_MODE === '1'")
        for tool in ("plugin-manager", "plugin-market") if preset == "cordis" else ("plugin-manager",):
            name = f"name: '@deepseek-ai/dsh-{tool}/tools'"
            gate = name + "\n            disabled: !!js "
            replace_once(path, gate + "\"!ctx.get('profileContext')\"",
                         gate + "\"process.env.DSH_APP_SAFE_MODE === '1' || !ctx.get('profileContext')\"")
    shutil.copyfile(HERE / "android.patch.yml", root / "android.patch.yml")


OFFICE_PACKAGES = {"libreoffice-kit", "libreoffice-kit-wasm"}


def include(path, dsh):
    if path.name == ".package-lock.json" or path.name.endswith((".map", ".ts", ".mts", ".cts", ".node", ".so", ".a", ".o")):
        return False
    if dsh and path.parts[1] == "libreoffice-kit-wasm":
        # Keep the upstream engine manifest, rebuild inputs and notices intact.
        return True
    # This package carries the license table for the libraries linked into its WASM build here.
    if path == Path("@img/sharp-wasm32/README.md"):
        return True
    if path.name.lower().startswith(("readme.", "changelog.", "contributing.")):
        return False
    if any(p in ("test", "tests", "docs", "examples", "__tests__", ".bin", ".github") for p in path.parts):
        return False
    if dsh:
        package = path.parts[1]
        if package == "libreoffice-kit":
            return "frame-forwarding" not in path.parts
        if package.startswith("dsh-experimental-") and package != "dsh-experimental-plugin-market-bundle":
            return False
        if package.startswith(("dsh-cua", "libreoffice-kit-")) or "src" in path.parts:
            return False
        if "locale" in path.parts and path.suffix == ".json" and path.name not in ("en.json", "zh.json"):
            return False
    elif path.parts[0] == "node-pty":
        return path.parts[1] == "lib" or path.name in ("package.json", "LICENSE")
    elif path.parts[0] in ("sherpa-onnx-node", "node-addon-api", "koffi"):
        return False
    return True


def write_archive(root, target):
    total = 0
    blocks = 0
    directories = set()
    with target.open("wb") as out, gzip.GzipFile(filename="", fileobj=out, mode="wb", mtime=0, compresslevel=5) as gz:
        with tarfile.open(fileobj=gz, mode="w|") as tar:
            for path in sorted(root.rglob("*")):
                if not path.is_file():
                    continue
                info = tarfile.TarInfo(path.relative_to(root).as_posix())
                info.size = path.stat().st_size
                total += info.size
                # Budget a 4 KiB inode per entry in addition to rounded data blocks on F2FS.
                blocks += 1 + (info.size + 4095) // 4096
                directories.update(path.relative_to(root).parents)
                with path.open("rb") as src:
                    tar.addfile(info, src)
    directories.discard(Path("."))
    install_bytes = (blocks + 2 * len(directories)) * 4096
    return {"asset": target.name, "uncompressedBytes": total, "installBytes": install_bytes, **metadata(target)}


def layer_files(directory, dsh, *, overrides=False):
    for base in sorted(directory.iterdir()):
        if (base.name == "@deepseek-ai") != dsh or not base.is_dir():
            continue
        if base.is_symlink():
            if overrides:
                raise ValueError("Unexpected overlay symlink")
            continue
        for file in sorted(base.rglob("*")):
            rel = file.relative_to(directory)
            if file.is_symlink():
                if overrides:
                    raise ValueError(f"Unexpected overlay symlink: {rel}")
                continue
            if file.is_file() and include(rel, dsh):
                yield rel, file


def install_tools(root, data):
    dest = root / "node_modules/@dsh-go/tools"
    shutil.copytree(data, dest)
    for name in ("tools.mjs", "phone-bridge.mjs"):
        shutil.copyfile(HERE / name, dest / name)
    pip, = (dest / "python/lib/python3.14/ensurepip/_bundled").glob("pip-*.whl")
    (dest / "python.json").write_text(json.dumps({
        "extensions": SPEC["pythonExtensions"], "pip": pip.relative_to(dest).as_posix(),
    }))
    replace_once(root / "node_modules/node-pty/lib/utils.js", "function loadNativeModule(name) {",
                 """function loadNativeModule(name) {
    if (process.platform === 'android' && name === 'pty') {
        const path = require('node:path');
        const dir = path.dirname(process.execPath);
        const addon = { exports: {} };
        process.dlopen(addon, path.join(dir, 'libdshpty.so'));
        return { dir, module: addon.exports };
    }""")


def layer(kind, modules, assets, overlay, tools=None, *, office=True):
    dsh = kind == "dsh"
    inputs = [Path(__file__)]
    if dsh:
        inputs += [HERE / "android.patch.yml", HERE / "publish.mjs", HERE / "plugin_page.js",
                   *(RUNTIME / "patches" / p for p in SPEC["requiredPatches"])]
    # npm_tree publishes an immutable directory keyed by both npm inputs. A JS
    # edit should never walk every file in the third-party dependency tree.
    digest = hashlib.sha256(modules.parent.name.encode())
    if dsh and not office:
        digest.update(b"without-office")
    if not dsh and tools:
        inputs += [HERE / "tools.mjs", HERE / "phone-bridge.mjs", tools.parent / "files.json"]
        digest.update(tools.parent.name.encode())
    for path in inputs:
        digest.update(sha(path).encode())
    overrides = {}
    if dsh and overlay:
        overrides = dict(layer_files(overlay, True, overrides=True))
        if not overrides:
            raise ValueError("No runtime files in overlay")
        for path, file in overrides.items():
            if len(path.parts) == 3 and path.name == "package.json":
                if sha(file) != sha(modules / path):
                    raise ValueError(f"Update package-lock.json for changed package metadata: {path}")
            digest.update(path.as_posix().encode() + b"\0" + sha(file).encode())
    target = CACHE / f"{kind}.tgz"
    stamp = CACHE / f"{kind}.json"
    saved = json.loads(stamp.read_text()) if stamp.exists() else {}
    if saved.get("key") != digest.hexdigest() or not target.exists() or sha(target) != saved["archive"]["sha256"]:
        with tempfile.TemporaryDirectory(dir=CACHE) as temp:
            root = Path(temp) / "layer"
            files = dict(layer_files(modules, dsh))
            files.update(overrides)
            for path, source in files.items():
                if dsh and not office and path.parts[1] in OFFICE_PACKAGES:
                    continue
                dest = root / "node_modules" / path
                dest.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(source, dest)
            if dsh:
                android_modules(root)
            else:
                if tools:
                    install_tools(root, tools)
                    shutil.copyfile(modules / "node-addon-api/LICENSE.md", root / "node_modules/node-pty/node-addon-api-LICENSE.md")
                # The launcher passes --expose-internals. No require-builtin binary is shipped.
                (root / "node_modules/node-addon-require-builtin/lib/index.js").write_text("exports.requireBuiltin = require;\n")
            archive = Path(temp) / target.name
            saved = {"key": digest.hexdigest(), "archive": write_archive(root, archive)}
            archive.replace(target)
            stamp.write_text(json.dumps(saved))
        print(f"Built {target.name}")
    else:
        print(f"Reusing {target.name}")
    dest = assets / target.name
    if not dest.exists() or sha(dest) != saved["archive"]["sha256"]:
        shutil.copyfile(target, dest)
    return saved["archive"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("abi", choices=TARGETS)
    parser.add_argument("--offline", action="store_true")
    parser.add_argument("--without-office", action="store_true", help="Omit the LibreOffice Kit engine and previews")
    parser.add_argument("--overlay", type=Path, help="Local @deepseek-ai/<package>/lib overrides before Android patches")
    args = parser.parse_args()
    if args.overlay and not (args.overlay / "@deepseek-ai").is_dir():
        parser.error("--overlay must contain @deepseek-ai/")
    CACHE.mkdir(parents=True, exist_ok=True)
    output = RUNTIME / "out-native" / args.abi
    assets = output / "assets/runtime"
    assets.mkdir(parents=True, exist_ok=True)
    libs = build(args.abi, output / "jniLibs" / args.abi, args.offline)
    modules = npm_tree(args.offline)
    version = json.loads((modules / "@deepseek-ai/dsh/package.json").read_text())["version"]
    if version != json.loads((RUNTIME / "engine.json").read_text())["dshVersion"]:
        raise SystemExit("Native DSH version disagrees with runtime/engine.json")
    output_libs = output / "jniLibs" / args.abi
    commands, tools = build_tools(args.abi, output_libs, args.offline)
    libs.update(commands)
    libs.update(build_pty(args.abi, output_libs, modules, args.offline))
    layers = {name: layer(name, modules, assets, args.overlay, tools, office=not args.without_office)
              for name in ("deps", "dsh")}
    layers["dsh"]["officeKit"] = not args.without_office
    data = dict(schema=3, abi=args.abi, nodeVersion=SPEC["nodeVersion"], dshVersion=version,
                dshPatches=SPEC["requiredPatches"], layers=layers, jniLibs=libs)
    key = hashlib.sha256(json.dumps(data, sort_keys=True).encode()).hexdigest()
    data["runtimeVersion"] = f"native-{version}-{key[:16]}"
    manifest = assets / "manifest.json"
    text = json.dumps(data, indent=2) + "\n"
    if not manifest.exists() or manifest.read_text() != text:
        manifest.write_text(text)
    print(data["runtimeVersion"])


if __name__ == "__main__":
    main()
