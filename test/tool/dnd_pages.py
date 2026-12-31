"""Read four disposable pages through the installed DSH virtual display. No main display or input."""

import argparse
from contextlib import ExitStack
import hashlib
import math
import os
from pathlib import Path
import re
import statistics
import subprocess
import tempfile

from dnd_virtual import run as fixture
import run_dnd


def check_idle():
    power = fixture.shell("dumpsys", "power")
    policy = fixture.shell("dumpsys", "window", "policy")
    fixture.require("mWakefulness=Awake" in power and "showing=false" in policy and "showing=true" not in policy,
                    "Unlock the test device before starting a display")
    info = fixture.shell("dumpsys", "display")
    displays = [line for line in info.splitlines() if "mBaseDisplayInfo=" in line and "dsh" in line.lower()]
    fixture.require(not displays, "An existing DSH virtual display is active, left untouched")


def check_target(apk):
    serial = os.environ.get("ANDROID_SERIAL")
    fixture.require(serial and re.fullmatch(r"[A-Za-z0-9._:-]+", serial), "Set ANDROID_SERIAL to one test device")
    fixture.require(any(row.split() == [serial, "device"] for row in fixture.adb("devices").splitlines()),
                    "The chosen device is not ready")
    packages = fixture.shell("pm", "list", "packages", "-u", "dsh.fixture").splitlines()
    fixture.require(not any("package:" + name in packages for name in fixture.PAGE_APPS), "Existing fixture data")
    path = fixture.installed_path(fixture.DSH)
    with apk.open("rb") as stream:
        digest = hashlib.file_digest(stream, "sha256").hexdigest()
    fixture.require(fixture.shell("sha256sum", path).split()[0] == digest, "Wrong DSH build")
    check_idle()
    return path


def verify_reads(lines, samples):
    latencies = []
    for index in range(len(fixture.PAGE_APPS)):
        for attempt in range(1, samples + 1):
            prefix = f"PAGE sample {index} {attempt} "
            matches = [s for s in lines if s.startswith(prefix)]
            fixture.require(len(matches) == 1 and matches[0].endswith(" ready=true"),
                            f"Missing fresh page {index}/{attempt}")
            elapsed = matches[0][len(prefix):].split()[0]
            fixture.require(elapsed.isdigit(), "Missing read duration")
            latencies.append(int(elapsed))
    latencies.sort()
    return len(latencies), statistics.median(latencies), latencies[math.ceil(len(latencies) * .95) - 1]


def verify_decoded(output, orientations):
    pages = re.findall(r"dndPage=(portrait|landscape) (\d+) (\d+) (true|false) (true|false) (true|false) (true|false)", output)
    expected = {(direction, str(index)) for direction in orientations for index in range(len(fixture.PAGE_APPS))}
    correct = set()
    for direction, index, elapsed, title, body, poor, image in pages:
        print(f"Decoded {direction} {index} ({elapsed} ms) title={title} body={body} poor={poor} image={image}", flush=True)
        if title == body == "true" and poor == image == ("false" if index == "0" else "true"):
            correct.add((direction, index))
    fixture.require(len(pages) == len(expected) and correct == expected and "OK (1 test)" in output,
                    "Missing page content")


def read_pages(apk, folder, orientation, samples):
    orientations = ("portrait", "landscape") if orientation == "both" else (orientation,)
    fixture.require(all(o in ("portrait", "landscape") for o in orientations), "Unknown orientation")
    path = check_target(apk)
    run_dnd.verify_apks()
    with run_dnd.isolated_device() as adb, ExitStack() as cleanup:
        uids = []
        for name in fixture.PAGE_APPS:
            package = folder / (name + ".apk")
            fixture.require("Success" in adb("install", "--no-incremental", "-R", str(package), timeout=90),
                            "Fixture installation failed")
            cleanup.callback(fixture.remove, name)
            match = re.fullmatch(r"package:" + re.escape(name) + r" uid:(\d+)", adb("shell", "pm", "list",
                                                                                     "packages", "-U", name))
            uids.append(fixture.require(match, "Fixture identity missing")[1])
        source = fixture.installed_path(fixture.PAGE_APPS[0])
        for orientation in orientations:
            check_idle()
            print("Testing isolated virtual display", orientation, flush=True)
            result = adb("shell", "-T", f"CLASSPATH={source}:{path}", "app_process", "/system/bin",
                         "dsh.fixture.ReadPages", orientation, str(samples), *uids, required=False, timeout=90 + 20 * samples)
            lines = [s for s in result.splitlines() if s.startswith("PAGE ")]
            for line in lines:
                print(line, flush=True)
            fixture.require("PAGE complete" in lines, "Virtual page capture failed")
            display = next((int(s.split()[-1]) for s in lines if s.startswith("PAGE released ")), None)
            states = fixture.states()
            fixture.require(display and display > 0 and 0 in states and display not in states, "Unverified release")
            count, median, p95 = verify_reads(lines, samples)
            print(f"Verified {count} fresh frames, read median {median:g} ms, P95 {p95} ms (excludes launch and OCR)")
        # Decode both orientations in one process. Cold model startup belongs to the first page only.
        try:
            output = adb("shell", "am", "instrument", "-w", "-r", "-e", "class",
                         "dsh.app.phone.DndPageReadTest", f"{run_dnd.TEST_PACKAGE}/{run_dnd.RUNNER}", timeout=90)
        except subprocess.TimeoutExpired as error:
            progress = re.findall(rb"dndPage=(portrait|landscape) (\d+) ", error.stdout or b"")
            raise SystemExit(f"Page decoding timed out after {len(progress)} receipts") from None
        verify_decoded(output, orientations)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apk", type=Path, required=True)
    parser.add_argument("--samples", type=int, choices=range(2, 21), default=4)
    parser.add_argument("--orientation", choices=("portrait", "landscape", "both"), default="both")
    args = parser.parse_args()
    run_dnd.check_host(1, 61)
    run_dnd.build_side_apk()
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        fixture.build(folder, pages=True)
        read_pages(args.apk, folder, args.orientation, args.samples)


if __name__ == "__main__":
    main()
