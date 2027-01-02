"""End-to-end check on the empty, swipe-only Android emulator named dsh_lock."""

import argparse
from contextlib import ExitStack
import hashlib
import os
from pathlib import Path
import re
import secrets
import subprocess
import tempfile
import threading
import time
import zipfile

HERE = Path(__file__).resolve().parent
NOTES, EDITOR, SINGLE = APPS = ("dsh.fixture.notes", "dsh.fixture.editor", "dsh.fixture.single")
DSH = "app.littlefish.android"
PAGE_APPS = tuple("dsh.fixture." + name for name in ("readable", "canvas", "mixed", "late"))


def require(value, message):
    if not value:
        raise SystemExit(message)
    return value


def adb(*args):
    return subprocess.check_output(["adb", *args], text=True, timeout=60).strip()


def shell(*args):
    return adb("shell", *args)


def installed_path(package):
    path = shell("pm", "path", package).removeprefix("package:")
    require(re.fullmatch(r"/data/app/[\w~=/.-]+/base.apk", path), "Expected one installed base APK")
    return path


def check_device(apk):
    require(re.fullmatch(r"emulator-\d+", os.environ.get("ANDROID_SERIAL", "")), "Select the test Android emulator")
    require(adb("emu", "avd", "name").splitlines()[:1] == ["dsh_lock"], "Only the disposable dsh_lock AVD is allowed")
    require(shell("getprop", "ro.kernel.qemu") == "1" and shell("getprop", "ro.product.model").startswith("sdk_gphone"),
            "Expected a stock Android emulator")
    require(shell("locksettings", "get-disabled") == "false", "Use a swipe-only test lock")
    policy = shell("dumpsys", "window", "policy")
    require("secure=false" in policy and "secure=true" not in policy and "showing=false" in policy,
            "The empty emulator must be awake, unlocked and have no credential")
    packages = shell("pm", "list", "packages", "-u", "dsh.fixture").splitlines()
    require(not any(f"package:{app}" in packages for app in APPS), "Existing test app or retained data, left untouched")
    path = installed_path(DSH)
    with apk.open("rb") as stream:
        digest = hashlib.sha256()
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    require(shell("sha256sum", path).split()[0] == digest.hexdigest(), "Installed DSH does not match the requested APK")
    return path


def build(folder, *, pages=False):
    apps = PAGE_APPS if pages else APPS
    activity, client = ("PageActivity", "ReadPages") if pages else ("SampleActivity", "DisplaySwitch")
    sdk = Path(os.environ["ANDROID_HOME"])
    tools = sdk / "build-tools/36.0.0"
    api = sdk / "platforms/android-36/android.jar"

    def run(*args, **kwargs):
        subprocess.run(args, cwd=folder, check=True, timeout=90, stdout=subprocess.DEVNULL, **kwargs)

    classes = folder / "classes"
    classes.mkdir()
    run("javac", "-source", "8", "-target", "8", "-Xlint:-options", "-classpath", api, "-d", classes,
        HERE / f"{activity}.java", HERE / f"{client}.java", HERE / "FixturePeer.java")
    run(tools / "d8", "--min-api", "34", "--lib", api, "--output", folder, *classes.rglob("*.class"))
    # This short-lived key signs only the disposable counter applications.
    env = dict(os.environ, DSH_FIXTURE_PASS=secrets.token_hex(16))
    run("keytool", "-genkeypair", "-alias", "fixture", "-keystore", "fixture.p12", "-keyalg", "RSA",
        "-dname", "CN=DSH Fixture", "-storepass:env", "DSH_FIXTURE_PASS", "-validity", "2", env=env)
    for app in apps:
        (folder / "AndroidManifest.xml").write_text(f"""<manifest xmlns:android="http://schemas.android.com/apk/res/android"
                package="{app}" android:versionCode="1">
            <uses-sdk android:minSdkVersion="34" android:targetSdkVersion="35"/>
            <application android:resizeableActivity="true" android:theme="@android:style/Theme.Material.NoActionBar">
                <activity android:name="dsh.fixture.{activity}" android:exported="true"
                          android:launchMode="{'singleTask' if app == SINGLE else 'standard'}">
                    <intent-filter>
                        <action android:name="android.intent.action.MAIN"/>
                        <category android:name="android.intent.category.LAUNCHER"/>
                    </intent-filter>
                </activity>
            </application>
        </manifest>""", encoding="utf-8")
        run(tools / "aapt2", "link", "-I", api, "--manifest", "AndroidManifest.xml", "-o", "base.apk")
        with zipfile.ZipFile(folder / "base.apk", "a") as archive:
            archive.write(folder / "classes.dex", "classes.dex")
        run(tools / "zipalign", "-f", "4", "base.apk", "aligned.apk")
        run(tools / "apksigner", "sign", "--ks", "fixture.p12", "--ks-pass", "env:DSH_FIXTURE_PASS",
            "--out", app + ".apk", "aligned.apk", env=env)


def states():
    result = {}
    for line in shell("dumpsys", "display").splitlines():
        match = re.search(r"mBaseDisplayInfo=.*displayId (\d+),.* state ([A-Z_]+),", line)
        if match:
            result[int(match[1])] = match[2]
    return result


def sample_tasks():
    targets = []
    current = None
    for line in shell("dumpsys", "activity", "activities").splitlines():
        group = re.search(r"Display #(\d+)", line)
        if group:
            current = int(group[1])
        if "Hist  #" in line:
            for app in APPS:
                if app + "/" in line:
                    task = re.search(r" t(\d+)\b", line)
                    targets.append((current, app, require(task, "Missing task ID")[1]))
    return targets


def replace_window(display, primary):
    """Keep app, activity, task, content and geometry but replace the actual Android window."""
    def windows():
        dump = shell("dumpsys", "window", "windows")
        # am start -W may return with the temporary starting surface still above the new Activity.
        if f"Splash Screen {NOTES}" in dump:
            return []
        pattern = re.compile(r"Window #\d+ Window\{([0-9a-f]+) u\d+ " + re.escape(NOTES) + r"/dsh\.fixture\.SampleActivity\}")
        return [match[1] for section in re.split(r"(?=Window #\d+ Window\{)", dump)
                if (match := pattern.match(section)) and "mDrawState=HAS_DRAWN" in section and "isOnScreen=true" in section]

    tasks = sample_tasks()
    require(display > 0 and states().get(display) == "ON" and [t for t in tasks if t[0] == 0] == primary and
            [(screen, app) for screen, app, _ in tasks if screen != 0] == [(display, NOTES)],
            "Expected one disposable app on the owned display")
    deadline = time.monotonic() + 5
    old = windows()
    while len(old) != 1 and time.monotonic() < deadline:
        time.sleep(.1)
        old = windows()
    require(len(old) == 1 and sample_tasks() == tasks, "Original window missing")
    result = shell("am", "start", "-W", "--display", str(display), "--activity-clear-task", "--activity-no-animation",
                   "-n", f"{NOTES}/dsh.fixture.SampleActivity")
    require("Status: ok" in result, "Could not replace the test window")
    deadline = time.monotonic() + 5
    stable = None
    while time.monotonic() < deadline:
        new = windows()
        if len(new) == 1 and new != old and new == stable and sample_tasks() == tasks:
            return
        stable = new
        time.sleep(.1)
    raise SystemExit("Could not verify a new window in the original task")


def checkpoint(stage, display, primary):
    if stage == "replace":
        return replace_window(display, primary)
    if stage == "lock":
        require(states().get(0) == "ON", "The emulator was already asleep")
        shell("input", "keyevent", "223")
    deadline = time.monotonic() + 6
    while time.monotonic() < deadline:
        power = states()
        if power.get(0) == "OFF" and power.get(display) == "ON" and "showing=true" in shell("dumpsys", "window", "policy"):
            break
        time.sleep(.15)
    else:
        raise SystemExit("Expected keyguard, physical display off and the original virtual display on")
    tasks = sample_tasks()
    require([row for row in tasks if row[0] == 0] == primary, "A primary task moved, restarted or changed order")
    expected = {"lock": [NOTES], "editor": [EDITOR, NOTES], "notes": [NOTES, EDITOR]}[stage]
    require(all(screen in (0, display) for screen, _, _ in tasks), "Unexpected third display")
    require([app for screen, app, _ in tasks if screen == display] == expected,
            "Unexpected task order or duplicate launch")
    print(f"Locked, display 0 off, original virtual display on, verified {stage}", flush=True)


def verify_peer(dsh, orientation, cycles, tap="element"):
    ids = []
    for app in APPS:
        uid = re.fullmatch(r"package:" + re.escape(app) + r" uid:(\d+)", shell("pm", "list", "packages", "-U", app))
        ids.append(require(uid, "Missing sample UID")[1])
    # A standard app can have a second task. A singleton must never leave the primary screen.
    for app in (SINGLE, EDITOR):
        status = shell("am", "start", "-W", "--display", "0", "-n", f"{app}/dsh.fixture.SampleActivity")
        require("Status: ok" in status, "Could not prepare primary fixtures")
    primary = sample_tasks()
    require([(screen, app) for screen, app, _ in primary] == [(0, EDITOR), (0, SINGLE)], "Primary fixtures missing")
    command = ["adb", "shell", "-T", f"CLASSPATH={installed_path(NOTES)}:{dsh}",
               "app_process", "/system/bin", "dsh.fixture.DisplaySwitch", *ids, orientation, str(cycles), tap]
    with subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) as peer:
        timer = threading.Timer(60 + 30 * cycles, peer.kill)
        timer.start()
        try:
            passed = False
            expected = (["replace"] if tap == "coordinate" else []) + ["lock"] + ["editor", "notes"] * cycles
            checkpoints = []
            display_id = None
            for line in peer.stdout:
                if not line.startswith("DSH "):
                    continue
                message = line.strip()
                if message.startswith("DSH CHECK "):
                    _, _, stage, display = message.split()
                    require(len(checkpoints) < len(expected) and stage == expected[len(checkpoints)],
                            "Unexpected display checkpoint")
                    if display_id is None:
                        display_id = int(display)
                    require(display_id > 0 and int(display) == display_id, "Changed virtual display")
                    checkpoint(stage, display_id, primary)
                    checkpoints.append(stage)
                    peer.stdin.write("ok\n")
                    peer.stdin.flush()
                else:
                    print(message, flush=True)
                    passed = message == "DSH PASS"
            require(peer.wait() == 0 and passed and checkpoints == expected, "Virtual display test failed")
            require(display_id not in states(), "Virtual display was not released")
            require(sample_tasks() == primary, "Release changed a primary task or left a duplicate")
        finally:
            try:
                peer.stdin.close()
                peer.wait(timeout=8)
            except (BrokenPipeError, subprocess.TimeoutExpired):
                peer.kill()
                peer.wait()
            finally:
                timer.cancel()


def remove(package):
    require("Success" in adb("uninstall", package), f"Could not remove {package}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apk", type=Path, required=True, help="exact DSH APK already installed on this test AVD")
    parser.add_argument("--orientation", choices=("portrait", "landscape"), default="portrait")
    parser.add_argument("--cycles", type=int, choices=range(1, 11), default=1,
                        help="round trips between the two apps on the same locked display")
    parser.add_argument("--tap", choices=("element", "coordinate"), default="element",
                        help="tap by native element or the latest verified screenshot receipt")
    args = parser.parse_args()
    check_device(args.apk)
    with tempfile.TemporaryDirectory() as tmp, ExitStack() as cleanup:
        folder = Path(tmp)
        build(folder)
        dsh = check_device(args.apk)
        for app in APPS:
            require("Success" in adb("install", "--no-incremental", "-R", str(folder / (app + ".apk"))),
                    "Sample installation failed")
            cleanup.callback(remove, app)
        verify_peer(dsh, args.orientation, args.cycles, args.tap)


if __name__ == "__main__":
    main()
