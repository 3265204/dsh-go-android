"""Pinned Android Node distribution and the NDK targets."""

import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

HERE = Path(__file__).resolve().parent
RUNTIME = HERE.parent
CACHE = RUNTIME / ".cache/native"
SPEC = json.loads((HERE / "engine.json").read_text())
TARGETS = {"x86_64": "x86_64-linux-android", "arm64-v8a": "aarch64-linux-android"}


def sha(path):
    with path.open("rb") as file:
        return hashlib.file_digest(file, "sha256").hexdigest()


def metadata(path):
    return {"bytes": path.stat().st_size, "sha256": sha(path)}


def distribution(offline):
    release = SPEC["nodeVersion"] + "-" + SPEC["mobileRevision"]
    archive = CACHE / f"nodejs-mobile-android-{release}.zip"
    if not archive.exists():
        if offline:
            raise SystemExit(f"Missing offline input: {archive.name}")
        url = f"https://github.com/digidem/nodejs-mobile/releases/download/v{release}/{archive.name}"
        with tempfile.NamedTemporaryFile(dir=CACHE) as download:
            subprocess.run(["curl", "-fL", "--retry", "2", "-o", download.name, url], check=True)
            if sha(Path(download.name)) != SPEC["archiveSha256"]:
                raise SystemExit("Android Node download failed SHA-256 verification")
            shutil.copyfile(download.name, archive)
    if sha(archive) != SPEC["archiveSha256"]:
        raise SystemExit(f"Invalid Node archive: {archive.name}")
    return archive


def build(abi, output, offline):
    ndk = Path(os.environ.get("ANDROID_NDK_HOME") or os.environ.get("NDK") or "")
    toolchain = ndk / "toolchains/llvm/prebuilt/linux-x86_64"
    if not toolchain.is_dir():
        raise SystemExit("Set ANDROID_NDK_HOME to a Linux Android NDK (tested with r28c)")
    stamp = CACHE / f"libs-{abi}.json"
    inputs = [sha(f) for f in (Path(__file__), HERE / "main.cc", HERE / "files.c", HERE / "command.c", ndk / "source.properties")]
    inputs.append(SPEC["archiveSha256"])
    if stamp.exists():
        saved = json.loads(stamp.read_text())
        if saved["inputs"] == inputs and all((output / k).is_file() and metadata(output / k) == v
                                               for k, v in saved["files"].items()):
            print(f"Reusing {abi} Node and native libraries")
            return saved["files"]

    triple = TARGETS[abi]
    tools = toolchain / "bin"
    with tempfile.TemporaryDirectory(dir=CACHE) as temp:
        work = Path(temp)
        with zipfile.ZipFile(distribution(offline)) as z:
            for name in z.namelist():
                if name.startswith("include/node/"):
                    z.extract(name, work)
            with z.open(f"bin/{abi}/libnode.so") as src, (work / "libnode.so").open("wb") as dst:
                shutil.copyfileobj(src, dst)
        shutil.copyfile(toolchain / f"sysroot/usr/lib/{triple}/libc++_shared.so", work / "libc++_shared.so")
        flags = ["-O2", "-Iinclude/node", "-L.", "-Wl,-rpath,$ORIGIN", "-Wl,-z,max-page-size=16384"]
        for compiler, source, target, options in [
            ("clang++", "main.cc", "libdshnode.so", ["-std=c++20", "-fPIE", "-pie"]),
            ("clang", "files.c", "libdshfs.so", ["-fPIC", "-shared"]),
        ]:
            subprocess.run([tools / f"{triple}26-{compiler}", *flags, *options, HERE / source,
                            "-lnode", "-o", target], cwd=work, check=True)
        subprocess.run([tools / f"{triple}26-clang", "-Os", "-fPIE", "-pie", "-Wl,-z,max-page-size=16384",
                        HERE / "command.c", "-o", "libdshcmd.so"], cwd=work, check=True)
        output.mkdir(parents=True, exist_ok=True)
        files = {}
        for lib in sorted(work.glob("*.so")):
            subprocess.run([tools / "llvm-strip", "--strip-unneeded", lib], check=True)
            files[lib.name] = metadata(lib)
            lib.replace(output / lib.name)
    stamp.write_text(json.dumps({"inputs": inputs, "files": files}))
    return files
