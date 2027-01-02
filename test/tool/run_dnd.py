"""Run the phone-control regressions, optionally followed by an isolated ARM64 device check."""

import argparse
from contextlib import ExitStack, contextmanager
import json
import os
from pathlib import Path
import re
import shlex
import statistics
import subprocess
import time
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[2]
FLUTTER = ROOT / "src/flutter"
PACKAGE = "app.littlefish.android.test"
TEST_PACKAGE = PACKAGE + ".test"
RUNNER = "android.test.InstrumentationTestRunner"
FIXTURES = {f"{w}_{theme}_{px}" for w in (720, 1600) for theme in ("light", "dark") for px in (42, 22, 16)}
OUTPUT = FLUTTER / "build/app/outputs/apk"
APK = OUTPUT / "arm64/debug/app-arm64-debug.apk"
TEST_APK = OUTPUT / "androidTest/arm64/debug/app-arm64-debug-androidTest.apk"


def gradle(*tasks, side=False):
    args = shlex.split(os.environ.get("GRADLE_ARGS", ""))
    env = dict(os.environ, DSH_SIDE_BUILD="1" if side else "0", DSH_RUN_BUILD="0")
    subprocess.run(["./gradlew", *args, "-Ptarget-platform=android-arm64", *tasks],
                   check=True, cwd=FLUTTER / "android", env=env)


def check_host(rounds, seed):
    subprocess.run(["python3", "-B", "-m", "unittest", "discover", "-s", "test/tool", "-p", "test_dnd.py"],
                   cwd=ROOT, check=True)
    subprocess.run(["make", "setup-flutter"], cwd=ROOT, check=True)
    for i in range(rounds):
        print(f"DND round {i + 1}/{rounds}, Flutter seed {seed + i}", flush=True)
        subprocess.run([
            os.environ.get("FLUTTER", "flutter"), "test", "--no-pub", "--reporter=expanded",
            f"--test-randomize-ordering-seed={seed + i}", "../../test/flutter/phone",
            "../../test/flutter/onboarding", "../../test/flutter/fork_regressions_test.dart",
        ], check=True, cwd=FLUTTER)
        # Never count a cached test result as another stress iteration.
        gradle(":app:testArm64DebugUnitTest", "--tests", "dsh.app.phone.*", "--rerun")
        results = FLUTTER / "build/app/test-results/testArm64DebugUnitTest"
        suites = [ElementTree.parse(path).getroot() for path in results.glob("TEST-dsh.app.phone.*.xml")]
        passed = sum(int(suite.get("tests")) - int(suite.get("skipped")) for suite in suites)
        if not passed:
            raise SystemExit("No Android phone regressions ran")
        print(f"{passed} Android phone tests passed", flush=True)


def build_side_apk():
    gradle(f"-Ptarget={ROOT / 'test/tool/dnd_device.dart'}", ":app:verifyArm64DebugRuntime",
           ":app:assembleArm64Debug", ":app:assembleArm64DebugAndroidTest", side=True)
    verify_apks()


def verify_apks():
    subprocess.run(["python3", "test/tool/verify_native_apk.py", APK], check=True, cwd=ROOT)
    tools = Path(os.environ["ANDROID_HOME"]) / "build-tools"
    aapt = next(path for path in sorted(tools.glob("*/aapt"), reverse=True) if path.is_file())
    badging = subprocess.check_output([aapt, "dump", "badging", APK], text=True)
    match = re.search(r"^package: name='([^']+)' versionCode='(\d+)' versionName='([^']+)'", badging, re.M)
    if not match or match[1] != PACKAGE or "application-debuggable" not in badging:
        raise SystemExit("Refusing to install anything except the isolated debug APK")
    manifest = subprocess.check_output([aapt, "dump", "xmltree", TEST_APK, "AndroidManifest.xml"], text=True)
    if (f'package="{TEST_PACKAGE}"' not in manifest or f'"{RUNNER}"' not in manifest or
            not re.search(r'android:targetPackage[^=]*="' + re.escape(PACKAGE) + '"', manifest)):
        raise SystemExit("Unexpected instrumentation target")
    print(f"Test APK {match[3]} ({match[2]})", flush=True)


def check_ocr(adb):
    try:
        output = adb("shell", "am", "instrument", "-w", "-r", "-e", "class",
                     "dsh.app.phone.DndScreenshotTest#testLocalRecognition", f"{TEST_PACKAGE}/{RUNNER}", timeout=90)
    except subprocess.TimeoutExpired as error:
        stages = re.findall(rb"dndStage=(\d+_(?:light|dark)_\d+/[a-z]+)", error.stdout or b"")
        last = stages[-1].decode() if stages else "startup"
        raise SystemExit(f"Device OCR timed out during {last}") from None
    cases = re.findall(r"dndOcr=(\d+_(?:light|dark)_\d+) (\d+) ([01])", output)
    print("Synthetic OCR (ms)", {name: int(ms) for name, ms, ok in cases if ok == "1"}, flush=True)
    print("Direct RGBA reads", output.count("dndRgba=borrowed"), "of", len(cases), flush=True)
    passed = {name for name, _, ok in cases if ok == "1"}
    if "OK (1 test)" not in output or passed != FIXTURES or len(cases) != len(FIXTURES):
        missed = [(name, ms) for name, ms, ok in cases if name in FIXTURES and ok == "0"]
        if missed:
            reasons = dict(re.findall(r"dndMiss=(\d+_(?:light|dark)_\d+)/([A-Za-z_]+)", output))
            labels = [f"{name}/{reasons.get(name, 'unmatched')} {ms} ms" for name, ms in missed]
            raise SystemExit("Device OCR failed for " + ", ".join(labels))
        stages = re.findall(r"dndStage=(\d+_(?:light|dark)_\d+/[a-z]+)", output)
        raise SystemExit("Device OCR failed during " + (stages[-1] if stages else "startup"))


def measure_ocr(adb):
    expected = {f"{i}_{theme}_{size}" for i in range(10) for theme in ("light", "dark")
                for size in (16, 18, 20, 22, 24, 28, 32, 42)}
    pattern = r"dndBenchmark=(\d+_(?:light|dark)_\d+) (\d+) ([01])"
    try:
        output = adb("shell", "am", "instrument", "-w", "-r", "-e", "class",
                     "dsh.app.phone.DndScreenshotTest#testRecognitionBenchmark", f"{TEST_PACKAGE}/{RUNNER}", timeout=180)
    except subprocess.TimeoutExpired as error:
        partial = (error.stdout or b"").decode("utf-8", errors="replace")
        done = [name for name, _, _ in re.findall(pattern, partial) if name in expected]
        last = done[-1] if done else "startup"
        raise SystemExit(f"OCR benchmark timed out after {len(set(done))}/{len(expected)} samples, "
                         f"last completed: {last}. Keep the test device awake.") from None
    cases = re.findall(pattern, output)
    if "OK (1 test)" not in output or {name for name, _, _ in cases} != expected or len(cases) != len(expected):
        raise SystemExit("Incomplete or duplicate OCR benchmark samples")
    misses = [name for name, _, hit in cases if hit == "0"]
    times = sorted(int(ms) for _, ms, _ in cases)
    print(f"OCR benchmark: {len(cases) - len(misses)}/{len(cases)} exact, "
          f"median {statistics.median(times)} ms, P95 {times[(len(times) * 95 + 99) // 100 - 1]} ms", flush=True)
    if misses:
        print("OCR benchmark misses:", ", ".join(misses), flush=True)


def check_display_switches(adb):
    output = adb("shell", "am", "instrument", "-w", "-r", "-e", "class",
                 "dsh.app.phone.DndDisplaySwitchTest", f"{TEST_PACKAGE}/{RUNNER}", timeout=60)
    if "OK (3 tests)" not in output:
        failures = re.findall(r"test=(test[A-Za-z]+)", output)
        raise SystemExit("Synthetic display switch test failed: " + (failures[-1] if failures else "startup"))
    print("Synthetic display switches passed (3 tests, local peer)", flush=True)


@contextmanager
def isolated_device():
    # Pin one authorized device for the entire install/run/cleanup cycle.
    listing = subprocess.check_output(["adb", "devices"], text=True)
    devices = [line.split()[0] for line in listing.splitlines() if line.split()[1:] == ["device"]]
    serial = os.environ.get("ANDROID_SERIAL") or (devices[0] if len(devices) == 1 else None)
    if serial not in devices:
        raise SystemExit("Select one authorized device with ANDROID_SERIAL")

    def adb(*args, required=True, timeout=20):
        result = subprocess.run(["adb", *args], capture_output=True, text=True, timeout=timeout,
                                env=dict(os.environ, ANDROID_SERIAL=serial))
        if required and result.returncode != 0:
            reason = re.search(r'INSTALL_[A-Z_]+', result.stderr + result.stdout)
            raise SystemExit(f"adb {args[0]} failed ({reason[0] if reason else result.returncode})")
        return result.stdout.strip()

    def remove(package):
        if "Success" not in adb("uninstall", package, timeout=60):
            raise SystemExit(f"Could not remove {package}")
        print(f"Removed {package}", flush=True)

    packages = adb("shell", "pm", "list", "packages", "-u", PACKAGE).splitlines()
    if any(f"package:{name}" in packages for name in (PACKAGE, TEST_PACKAGE)):
        raise SystemExit("An existing test installation or retained data was found. Left untouched.")
    if "arm64-v8a" not in adb("shell", "getprop", "ro.product.cpu.abilist").split(","):
        raise SystemExit("This device check requires ARM64")
    if int(adb("shell", "getprop", "ro.build.version.sdk")) < 34:
        raise SystemExit("Background displays require Android 14 or newer")
    with ExitStack() as cleanup:
        for name, apk in [(PACKAGE, APK), (TEST_PACKAGE, TEST_APK)]:
            if "Success" not in adb("install", "-R", "-t", str(apk), timeout=180):
                raise SystemExit(f"Could not install {name}")
            cleanup.callback(remove, name)
        yield adb


def check_device(*, ocr_only=False, headless=False, benchmark=False, rounds=1):
    with isolated_device() as adb:
        for i in range(rounds):
            print(f"Device OCR round {i + 1}/{rounds}", flush=True)
            check_ocr(adb)
            if benchmark:
                measure_ocr(adb)
        if ocr_only or benchmark:
            return
        check_display_switches(adb)
        if headless:
            return
        launch = adb("shell", "am", "start", "-W", "-n", f"{PACKAGE}/dsh.app.MainActivity", timeout=60)
        # am -W can time out before Flutter draws its first frame. Do not launch twice.
        if "Status: timeout" in launch:
            print("Still waiting for the test page's first frame", flush=True)
        elif "Status: ok" not in launch:
            raise SystemExit("Could not start the DND test page")
        deadline = time.monotonic() + 90
        while time.monotonic() < deadline:
            raw = adb("exec-out", "run-as", PACKAGE, "cat", "cache/dnd-result.json", required=False)
            if raw.startswith("{"):
                report = json.loads(raw)
                print(json.dumps(report, ensure_ascii=False, indent=2))
                if report.get("ok") is not True:
                    raise SystemExit("Device check failed")
                return
            time.sleep(0.5)
        raise SystemExit("No device result within 90 seconds")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rounds", type=int, default=1, help="number of host and optional device OCR repetitions")
    parser.add_argument("--seed", type=int, default=1, help="first Flutter order seed, incremented for each round")
    parser.add_argument("--device", choices=("all", "ocr", "headless", "benchmark"), nargs="?", const="all",
                        help="isolated APKs. headless runs OCR and simulated app switches, ocr checks 12 fixtures, "
                             "benchmark also measures 160 synthetic labels")
    args = parser.parse_args()
    if args.rounds < 1 or args.seed < 0:
        parser.error("rounds must be positive and seed non-negative")
    check_host(args.rounds, args.seed)
    if args.device:
        build_side_apk()
        check_device(ocr_only=args.device == "ocr", headless=args.device == "headless",
                     benchmark=args.device == "benchmark", rounds=args.rounds)
