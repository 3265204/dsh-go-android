"""Check the assembled APK, including the libraries selected at packaging time."""

import argparse
import hashlib
import json
from pathlib import Path
import tarfile
from zipfile import ZipFile

MACHINES = {"arm64-v8a": 183, "x86_64": 62}
SPEC = json.loads((Path(__file__).resolve().parents[2] / "runtime/native/engine.json").read_text())
LIBS = {
    "libnode.so", "libc++_shared.so", "libdshnode.so", "libdshfs.so", "libdshpty.so",
    "libdshbash.so", "libdshcmd.so", "libdshgit.so", "libdshgitremote.so", "libdshpython.so",
    "libpython3.14.so", "libcrypto_python.so", "libssl_python.so", "libsqlite3_python.so",
    *(f"libdshpy_{name}.so" for name in SPEC["pythonExtensions"]),
}
OBSOLETE = {"libproot.so", "libproot-loader.so", "libtawcroot.so", "libtalloc.so", "libandroid-shmem.so"}
PREFIX = "assets/runtime/"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def verify_entry(apk, name, metadata):
    require(apk.getinfo(name).file_size == metadata["bytes"], f"Wrong size: {name}")
    with apk.open(name) as stream:
        digest = hashlib.file_digest(stream, "sha256").hexdigest()
    require(digest == metadata["sha256"], f"Wrong digest: {name}")


def verify_apk(path, abi):
    with ZipFile(path) as apk:
        entries = [it.filename for it in apk.infolist() if not it.is_dir()]
        require(len(entries) == len(set(entries)), "Duplicate APK entry")
        skills = "assets/phone/skills.mjs"
        source = Path(__file__).resolve().parents[2] / "src/flutter/android/app/src/main" / skills
        require(skills in entries and apk.read(skills) == source.read_bytes(),
                "APK phone skills differ from the source used by the chat regression")
        require(not any(name.startswith("assets/flutter_assets/assets/whale/") for name in entries),
                "Retired whale animation in Flutter assets")
        resources = apk.read("resources.arsc")
        for encoding in ("utf-8", "utf-16-le"):
            require("brand_whale_tail_path".encode(encoding) not in resources,
                    "Retired launcher path in Android resources")
        runtime = {name.removeprefix(PREFIX) for name in entries if name.startswith(PREFIX)}
        require(runtime == {"manifest.json", "deps.tgz", "dsh.tgz"}, f"Unexpected runtime: {runtime}")
        manifest = json.loads(apk.read(PREFIX + "manifest.json"))
        require(manifest["schema"] == 3 and manifest["abi"] == abi, "Wrong runtime schema or ABI")
        require(manifest["runtimeVersion"].startswith("native-"), "Missing native version")
        require(set(manifest["jniLibs"]) == LIBS, "Unexpected Node libraries")
        require(set(manifest["layers"]) == {"deps", "dsh"}, "Unexpected JS layers")
        for name in entries:
            require(Path(name).name not in OBSOLETE and not name.endswith(".tar.xz"), f"Obsolete file: {name}")
            if name.startswith("lib/"):
                require(name.startswith(f"lib/{abi}/"), f"Unexpected ABI: {name}")
                with apk.open(name) as stream:
                    header = stream.read(20)
                require(header[:6] == b"\x7fELF\x02\x01" and
                        int.from_bytes(header[18:20], "little") == MACHINES[abi], f"Wrong ELF: {name}")
        for lib, meta in manifest["jniLibs"].items():
            verify_entry(apk, f"lib/{abi}/{lib}", meta)
        pty = apk.read(f"lib/{abi}/libdshpty.so")
        require(b"/node_modules/node-pty/src/unix/pty.cc" not in pty, "Terminal contains a host build path")
        for layer, meta in manifest["layers"].items():
            require(meta["asset"] == f"{layer}.tgz", f"Wrong layer asset: {layer}")
            name = PREFIX + meta["asset"]
            verify_entry(apk, name, meta)
            with apk.open(name) as stream, tarfile.open(fileobj=stream, mode="r|gz") as tar:
                size = 0
                kit = "node_modules/@deepseek-ai/libreoffice-kit"
                required = set()
                if layer == "deps":
                    required.update("node_modules/@dsh-go/tools/" + f for f in ("phone-bridge.mjs", "tools.mjs", "python.json"))
                    required.add("node_modules/pnpm/bin/pnpm.mjs")
                if layer == "dsh" and meta.get("officeKit"):
                    required.update(kit + "/" + part for part in ("lib/index.js", "lib/cli.js", "lib/worker.js", "LICENSE"))
                    required.update(kit + "-wasm/" + part for part in (
                        "assets/dsoffice.wasm", "assets/dsoffice.data", "assets/dsoffice.cjs", "prebuilds.json",
                        "licenses/LICENSE", "sources/core-source.json",
                    ))
                for entry in tar:
                    allowed = entry.name.startswith("node_modules/") or (
                        layer == "dsh" and entry.name == "android.patch.yml")
                    require(entry.isfile() and allowed and
                            not entry.name.endswith((".node", ".so", ".tar.xz")), f"Unexpected JS file: {entry.name}")
                    if entry.name.startswith(kit):
                        require(layer == "dsh" and meta.get("officeKit"), "Office files in the wrong layer or build")
                    if entry.size:
                        required.discard(entry.name)
                    size += entry.size
                require(not required, f"Missing {layer} assets: {sorted(required)}")
            require(size == meta["uncompressedBytes"], f"Wrong layer size: {name}")
        return manifest["runtimeVersion"]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    parser.add_argument("--abi", choices=MACHINES, default="arm64-v8a")
    args = parser.parse_args()
    print(args.abi, verify_apk(args.apk, args.abi), "APK verified")
