"""Cross-compile the app's command-line programs. Keep every ELF in nativeLibraryDir."""

import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tarfile
import tempfile
import zipfile

from node_build import CACHE, HERE, RUNTIME, SPEC, TARGETS, distribution, metadata, sha

LOCK = HERE / "tools.lock.json"
SOURCES = json.loads(LOCK.read_text())
BASH = "bash-5.3"
GIT = "git-2.98.0"
CURL = "curl-8.24.0"
PYTHON = "3.14.11"
PYLIB = "python3.14"
PREBUILT = ("libpython3.14.so", "libcrypto_python.so", "libssl_python.so", "libsqlite3_python.so")
JOBS = f"-j{min(os.cpu_count() or 2, 8)}"


def source(name, base, offline):
    digest = SOURCES[name]
    dest = CACHE / "sources" / name
    dest.parent.mkdir(parents=True, exist_ok=True)
    if not dest.exists():
        if offline:
            raise SystemExit(f"Missing offline input: {name}")
        with tempfile.NamedTemporaryFile(dir=dest.parent) as tmp:
            subprocess.run(["curl", "-fsSL", "--retry", "2", "-o", tmp.name, f"{base}/{name}"], check=True)
            if sha(Path(tmp.name)) != digest:
                raise SystemExit(f"Invalid download: {name}")
            Path(tmp.name).replace(dest)
    if sha(dest) != digest:
        raise SystemExit(f"Invalid cached source: {name}")
    return dest


def unpack(archive, dest):
    with tarfile.open(archive) as tar:
        tar.extractall(dest, filter="data")


def compile_commands(work, libs, data, abi, offline, tools):
    triple = TARGETS[abi]
    cc = tools / f"{triple}26-clang"
    linker = "-Wl,-z,max-page-size=16384 -Wl,--gc-sections"
    env = dict(os.environ, CC=str(cc), AR=str(tools / "llvm-ar"), RANLIB=str(tools / "llvm-ranlib"),
               STRIP=str(tools / "llvm-strip"), PKG_CONFIG="false", CC_FOR_BUILD="gcc -std=gnu17",
               LDFLAGS=linker, LC_ALL="C")
    for key in ("CPPFLAGS", "CFLAGS", "CXXFLAGS", "CPATH", "LIBRARY_PATH", "CONFIG_SITE"):
        env.pop(key, None)
    flags = f"-Os -ffunction-sections -fdata-sections -ffile-prefix-map={work}=."
    cross = [f"--host={triple}", "--build=x86_64-linux-gnu", "--prefix=/system"]

    def run(cwd, *args):
        subprocess.run(args, cwd=cwd, env=env, check=True)

    print(f"Preparing Android Python for {abi}", flush=True)
    unpack(source(f"python-{PYTHON}-{triple}.tar.gz", f"https://www.python.org/ftp/python/{PYTHON}", offline), work)
    prefix = work / "prefix"
    lib = prefix / "lib"
    for name in PREBUILT:
        shutil.copyfile(lib / name, libs / name)
    for mod in SPEC["pythonExtensions"]:
        file, = (lib / PYLIB / "lib-dynload").glob(f"{mod}.*.so")
        shutil.copyfile(file, libs / f"libdshpy_{mod}.so")
    shutil.copytree(lib / PYLIB, data / "python/lib" / PYLIB,
                    ignore=shutil.ignore_patterns("lib-dynload", "test", "tests", "__pycache__", "*.pyc",
                                                  "idlelib", "tkinter", "turtledemo", "config-*-linux-android"))
    # Preload CPython's own OpenSSL and SQLite libraries. Android's linker does not
    # inherit the launcher's RUNPATH when a Python extension is loaded later.
    run(work, cc, "-Os", "-fPIE", "-pie", "-Wl,-rpath,$ORIGIN", *linker.split(),
        f"-I{prefix / 'include' / PYLIB}", f"-L{lib}", HERE / "python.c", "-Wl,--no-as-needed",
        "-lcrypto_python", "-lssl_python", "-lsqlite3_python", "-lpython3.14", "-o", libs / "libdshpython.so")

    print(f"Building Bash for {abi}", flush=True)
    gnu = "https://mirrors.kernel.org/gnu/bash"
    bash = work / BASH
    unpack(source(BASH + ".tar.gz", gnu, offline), work)
    for patch in sorted(n for n in SOURCES if n.startswith("bash53-")):
        run(bash, "patch", "-s", "-p0", "--fuzz=0", "--batch", "-i", source(patch, gnu + "/bash-5.3-patches", offline))
    # Bash's psize.sh probes the build host. Keep the threshold stable for the runtime
    # digest. At run time Bash checks F_GETPIPE_SZ before using a pipe on Android.
    env["CFLAGS"] = flags + " -fPIE -fno-strict-aliasing -std=gnu17 -DHEREDOC_PIPESIZE=65536"
    run(bash, "./configure", *cross, "--disable-nls", "--enable-multibyte", "--without-bash-malloc",
        "--enable-readline", "bash_cv_termcap_lib=gnutermcap", "--enable-progcomp", "--disable-rpath", "bash_cv_job_control_missing=present",
        "bash_cv_sys_siglist=yes", "bash_cv_func_sigsetjmp=present", "bash_cv_unusable_rtsigs=no",
        "ac_cv_func_mbsnrtowcs=no", "bash_cv_dev_fd=whacky", "bash_cv_getcwd_malloc=yes")
    run(bash, "make", JOBS, "bash")
    shutil.copyfile(bash / "bash", libs / "libdshbash.so")

    print(f"Building Git HTTP transport for {abi}", flush=True)
    curl = work / CURL
    unpack(source(CURL + ".tar.xz", "https://curl.se/download", offline), work)
    env["CFLAGS"] = flags + " -fPIC"
    disabled = "shared docs manual ldap ldaps rtsp dict file ftp imap gopher mqtt telnet pop3 smb smtp tftp websockets"
    omit = "libidn2 librtmp libssh2 libpsl brotli zstd nghttp2 ca-path ca-bundle"
    run(curl, "./configure", *cross, "--enable-static", f"--with-openssl={prefix}",
        *("--disable-" + key for key in disabled.split()), *("--without-" + key for key in omit.split()))
    run(curl, "make", JOBS, "-C", "lib")

    print(f"Building Git for {abi}", flush=True)
    git = work / GIT
    unpack(source(GIT + ".tar.xz", "https://mirrors.kernel.org/pub/software/scm/git", offline), work)
    # Bionic doesn't implement pthread cancellation. Keep the paired signal masks.
    run(git, "patch", "-s", "-p1", "--fuzz=0", "--batch", "-i", HERE / "git-bionic.diff")
    omit = "NSEC GETTEXT GECOS_IN_PWENT ICONV PERL PYTHON TCLTK RUST EXPAT OPENSSL REGEX INSTALL_HARDLINKS"
    run(git, "make", JOBS, f"CC={cc}", f"AR={env['AR']}", f"RANLIB={env['RANLIB']}",
        f"CFLAGS={flags} -fPIE -std=gnu17 -Wno-deprecated-declarations -Wno-error",
        f"LDFLAGS={linker} -Wl,-rpath,'$$ORIGIN'", f"CURL_CFLAGS=-I{curl}/include",
        f"CURL_LDFLAGS={curl}/lib/.libs/libcurl.a -L{lib} -lssl -lcrypto -lz",
        "PTHREAD_LIBS=", *(f"NO_{key}=1" for key in omit.split()), "NO_STRTOUMAX=1", "NO_SYS_POLL_H=1",
        "NO_POSIX_GOODIES=1", "HAVE_GETDELIM=1", "CSPRNG_METHOD=arc4random", 'SHELL_PATH_CQ="/system/bin/sh"',
        "SHELL=/bin/sh", "DEFAULT_PAGER=cat", "DEFAULT_EDITOR=vi", "prefix=/system", "git", "git-remote-http")
    shutil.copyfile(git / "git", libs / "libdshgit.so")
    shutil.copyfile(git / "git-remote-http", libs / "libdshgitremote.so")
    for directory in (git, bash, curl):
        shutil.copyfile(directory / "COPYING", data / (directory.name + "-COPYING"))
    for file in libs.iterdir():
        subprocess.run([tools / "llvm-strip", "--strip-unneeded", file], check=True)


def build_tools(abi, output, offline):
    ndk = Path(os.environ.get("ANDROID_NDK_HOME") or os.environ.get("NDK") or "")
    tools = ndk / "toolchains/llvm/prebuilt/linux-x86_64/bin"
    inputs = [LOCK, Path(__file__), HERE / "git-bionic.diff", HERE / "python.c", ndk / "source.properties"]
    digest = hashlib.sha256("".join(map(sha, inputs)).encode())
    digest.update(json.dumps(SPEC["pythonExtensions"]).encode())
    dest = CACHE / f"tools-{abi}-{digest.hexdigest()}"
    if not dest.exists():
        with tempfile.TemporaryDirectory() as work, tempfile.TemporaryDirectory(dir=CACHE) as staging:
            result = Path(staging) / "result"
            (result / "libs").mkdir(parents=True)
            compile_commands(Path(work), result / "libs", result / "data", abi, offline, tools)
            entries = {str(f.relative_to(result)): metadata(f) for f in sorted(result.rglob("*")) if f.is_file()}
            (result / "files.json").write_text(json.dumps(entries))
            result.rename(dest)
    entries = json.loads((dest / "files.json").read_text())
    files = {}
    for name, expected in entries.items():
        src = dest / name
        if src.is_symlink() or metadata(src) != expected:
            raise SystemExit(f"Invalid cached Android tool: {name}")
        if src.parent == dest / "libs":
            target = output / src.name
            if not target.exists() or metadata(target) != expected:
                shutil.copyfile(src, target)
            files[src.name] = expected
    return files, dest / "data"


def build_pty(abi, output, modules, offline):
    source_file = modules / "node-pty/src/unix/pty.cc"
    ndk = Path(os.environ.get("ANDROID_NDK_HOME") or os.environ.get("NDK") or "")
    tools = ndk / "toolchains/llvm/prebuilt/linux-x86_64/bin"
    with tempfile.TemporaryDirectory(dir=CACHE) as tmp:
        work = Path(tmp)
        with zipfile.ZipFile(distribution(offline)) as z:
            for name in z.namelist():
                if name.startswith("include/node/"):
                    z.extract(name, work)
        addon = work / "libdshpty.so"
        # node-pty embeds __FILE__ in its diagnostics. Keep the build machine's
        # directory out of both the APK and the runtime version digest.
        subprocess.run([tools / f"{TARGETS[abi]}26-clang++", "-Os", "-std=c++20", "-shared", "-fPIC",
                        "-DNAPI_VERSION=9", "-DNODE_GYP_MODULE_NAME=pty", "-Iinclude/node",
                        f"-ffile-prefix-map={modules}=node_modules", f"-ffile-prefix-map={work}=.",
                        f"-I{modules}/node-addon-api", "-Wl,-rpath,$ORIGIN", "-Wl,-z,max-page-size=16384",
                        "-Wl,--no-undefined", source_file, f"-L{output}", "-lnode", "-o", addon], cwd=work, check=True)
        subprocess.run([tools / "llvm-strip", "--strip-unneeded", addon], check=True)
        meta = metadata(addon)
        target = output / addon.name
        if not target.exists() or metadata(target) != meta:
            addon.replace(target)
        return {addon.name: meta}
