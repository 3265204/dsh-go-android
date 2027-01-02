"""Exercise device selection and cleanup with a fake adb only."""

from contextlib import nullcontext, redirect_stdout
import hashlib
import io
import os
from pathlib import Path
import tempfile
import subprocess
import unittest
from unittest.mock import patch

import dnd_pages
import run_dnd
from dnd_virtual import run as virtual


class DndRunnerTest(unittest.TestCase):
    def setUp(self):
        self.devices = "selected\tdevice\nother\tunauthorized\n"
        self.packages = ""
        self.fail_install = False
        self.ocr_ok = True
        self.switch_ok = True
        self.start_status = "ok"
        self.calls = []

    def fake_adb(self, command, *, env, **kwargs):
        self.assertEqual(command[0], "adb")
        self.assertEqual(env["ANDROID_SERIAL"], "selected")
        args = command[1:]
        self.calls.append(args)
        output = "Success"
        if args[:3] == ["shell", "pm", "list"]:
            self.assertIn("-u", args)
            output = self.packages
        elif args[:2] == ["shell", "getprop"]:
            output = "37" if args[-1].endswith("sdk") else "arm64-v8a"
        elif args[0] == "install":
            self.assertIn("-R", args)
            if self.fail_install and args[-1] == str(run_dnd.TEST_APK):
                return subprocess.CompletedProcess(command, 1, "", "INSTALL_FAILED")
        elif "dsh.app.phone.DndDisplaySwitchTest" in args:
            output = "OK (3 tests)" if self.switch_ok else "FAILURES!!!"
        elif args[:3] == ["shell", "am", "instrument"]:
            if self.ocr_ok is None:
                raise subprocess.TimeoutExpired(command, 90, output=b"dndStage=720_dark_16/acquire")
            output = "OK (1 test)\n" + "\n".join(
                f"dndOcr={width}_{theme}_{size} 45 {int(self.ocr_ok)}"
                for width in (720, 1600) for theme in ("light", "dark") for size in (16, 22, 42)
            )
        elif args[:3] == ["shell", "am", "start"]:
            output = "Status: " + self.start_status
        elif args[0] == "exec-out":
            output = '{"ok":true}'
        return subprocess.CompletedProcess(command, 0, output, "")

    def check(self, *, ocr_only=False, headless=False, rounds=1):
        with patch.dict(os.environ, ANDROID_SERIAL=""), patch("subprocess.check_output", return_value=self.devices), \
                patch("subprocess.run", side_effect=self.fake_adb), redirect_stdout(io.StringIO()):
            run_dnd.check_device(ocr_only=ocr_only, headless=headless, rounds=rounds)

    def test_headless_checks_display_switches_without_launching_the_settings_activity(self):
        for self.switch_ok in (True, False):
            self.calls.clear()
            if self.switch_ok:
                self.check(headless=True)
            else:
                with self.assertRaisesRegex(SystemExit, "display switch"):
                    self.check(headless=True)
            self.assertEqual(sum("dsh.app.phone.DndDisplaySwitchTest" in args for args in self.calls), 1)
            self.assertFalse(any(a[:3] == ["shell", "am", "start"] for a in self.calls))
            self.assertEqual(self.calls[-2:], [["uninstall", run_dnd.TEST_PACKAGE], ["uninstall", run_dnd.PACKAGE]])

    def test_timeout_reports_the_last_fixture_stage_and_cleans_up(self):
        self.ocr_ok = None
        with self.assertRaisesRegex(SystemExit, "720_dark_16/acquire"):
            self.check()
        self.assertEqual(self.calls[-2:], [["uninstall", run_dnd.TEST_PACKAGE], ["uninstall", run_dnd.PACKAGE]])

    def test_reports_each_miss_instead_of_the_last_successful_stage(self):
        report = ("dndOcr=720_light_22 140 0\ndndMiss=720_light_22/mismatch\n"
                  "dndOcr=1600_dark_22 80 0\ndndMiss=1600_dark_22/empty\n"
                  "dndStage=1600_dark_16/geometry\ndndOcr=1600_dark_16 80 1")
        with redirect_stdout(io.StringIO()), self.assertRaisesRegex(
                SystemExit, "720_light_22/mismatch 140 ms, 1600_dark_22/empty 80 ms"):
            run_dnd.check_ocr(lambda *args, **kwargs: report)

    def test_benchmark_timeout_reports_only_completed_fixture_ids(self):
        for partial, progress in (
            (None, "0/160.*startup"),
            (b"private output\ndndBenchmark=0_light_16 120 1\ndndBenchmark=0_light_18 42 0\n"
             b"dndBenchmark=0_light_20 20", "2/160.*0_light_18"),
        ):
            def interrupted(*args, **kwargs):
                raise subprocess.TimeoutExpired(["adb"], 180, output=partial)

            with self.assertRaisesRegex(SystemExit, progress) as caught:
                run_dnd.measure_ocr(interrupted)
            self.assertNotIn("private output", str(caught.exception))
            self.assertNotIn("exact", str(caught.exception))

    def test_ocr_benchmark_counts_misses_and_requires_each_sample_once(self):
        rows = [f"dndBenchmark={i}_{theme}_{size} {size} {int(i != 0)}" for i in range(10)
                for theme in ("light", "dark") for size in (16, 18, 20, 22, 24, 28, 32, 42)]

        def run(data):
            run_dnd.measure_ocr(lambda *args, **kwargs: "OK (1 test)\n" + "\n".join(data))

        with redirect_stdout(io.StringIO()) as output:
            run(rows)
        self.assertIn("144/160 exact, median 23.0 ms, P95 42 ms", output.getvalue())
        self.assertIn("0_light_16", output.getvalue())
        for data in (rows[:-1], rows + rows[:1], rows[:-1] + rows[:1]):
            with self.assertRaises(SystemExit):
                run(data)

    def test_screenshots_only_do_not_open_the_activity(self):
        self.check(ocr_only=True, rounds=3)
        self.assertEqual(sum(a[:3] == ["shell", "am", "instrument"] for a in self.calls), 3)
        self.assertEqual(sum(a[0] == "install" for a in self.calls), 2)
        self.assertFalse(any(a[:3] == ["shell", "am", "start"] for a in self.calls))

    def test_slow_first_frame_waits_for_an_actual_result_without_relaunch(self):
        self.start_status = "timeout"
        self.check()
        self.assertEqual(sum(call[:3] == ["shell", "am", "start"] for call in self.calls), 1)
        self.assertEqual(sum(call[0] == "exec-out" for call in self.calls), 1)
        self.calls.clear()
        self.start_status = "error"
        with self.assertRaisesRegex(SystemExit, "Could not start"):
            self.check()
        self.assertFalse(any(call[0] == "exec-out" for call in self.calls))

    def test_ambiguous_device_is_never_touched(self):
        self.devices += "another\tdevice\n"
        with self.assertRaises(SystemExit):
            self.check()
        self.assertEqual(self.calls, [])

    def test_retained_test_data_stops_before_install_or_cleanup(self):
        for name in (run_dnd.PACKAGE, run_dnd.TEST_PACKAGE):
            self.packages = "package:" + name
            with self.assertRaises(SystemExit):
                self.check()
        self.assertTrue(all(call[:3] == ["shell", "pm", "list"] for call in self.calls))

    def test_only_the_isolated_packages_are_launched_and_removed(self):
        self.packages = "package:app.littlefish.android\npackage:app.littlefish.android.run"
        self.check()
        self.assertIn(["shell", "am", "start", "-W", "-n", "app.littlefish.android.test/dsh.app.MainActivity"], self.calls)
        self.assertEqual([a[1] for a in self.calls if a[0] == "uninstall"], ["app.littlefish.android.test.test", "app.littlefish.android.test"])

    def test_failed_second_install_only_removes_our_first_install(self):
        self.fail_install = True
        with self.assertRaises(SystemExit):
            self.check()
        self.assertEqual([a[1] for a in self.calls if a[0] == "uninstall"], [run_dnd.PACKAGE])

    def test_ocr_failure_and_success_both_clean_up_in_reverse_order(self):
        for self.ocr_ok in (False, True):
            self.calls.clear()
            if self.ocr_ok:
                self.check()
            else:
                with self.assertRaises(SystemExit):
                    self.check()
            self.assertEqual(self.calls[-2:], [["uninstall", run_dnd.TEST_PACKAGE], ["uninstall", run_dnd.PACKAGE]])
            self.assertEqual(any(a[:3] == ["shell", "am", "start"] for a in self.calls), self.ocr_ok)


class VirtualDisplayRunnerTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.apk = Path(tmp.name) / "fixture.apk"
        self.apk.write_bytes(b"dsh")
        self.path = "/data/app/app.littlefish.android/base.apk"
        self.reads = {
            ("emu", "avd", "name"): "dsh_lock\nOK",
            ("shell", "getprop", "ro.kernel.qemu"): "1",
            ("shell", "getprop", "ro.product.model"): "sdk_gphone64_x86_64",
            ("shell", "locksettings", "get-disabled"): "false",
            ("shell", "dumpsys", "window", "policy"): "secure=false\nshowing=false",
            ("shell", "pm", "list", "packages", "-u", "dsh.fixture"): "",
            ("shell", "pm", "path", virtual.DSH): "package:" + self.path,
            ("shell", "sha256sum", self.path): hashlib.sha256(b"dsh").hexdigest() + "  " + self.path,
        }
        self.adb = patch.object(virtual, "adb", side_effect=lambda *args: self.reads[args])
        self.mock = self.adb.start()
        self.addCleanup(self.adb.stop)

    @patch.dict(os.environ, ANDROID_SERIAL="selected")
    def test_read_only_pages_require_an_unlocked_idle_device_and_exact_installed_build(self):
        self.reads.update({
            ("devices",): "selected\tdevice\nother\tunauthorized",
            ("shell", "dumpsys", "power"): "mWakefulness=Awake",
            ("shell", "dumpsys", "window", "policy"): "secure=true\nshowing=false",
            ("shell", "dumpsys", "display"): "mBaseDisplayInfo=DisplayInfo{displayId 0}",
        })
        self.assertEqual(dnd_pages.check_target(self.apk), self.path)
        for args, value in (
            (("devices",), "selected\toffline"),
            (("shell", "dumpsys", "window", "policy"), "secure=true\nshowing=true"),
            (("shell", "dumpsys", "power"), "mWakefulness=Dozing"),
            (("shell", "dumpsys", "display"), "mBaseDisplayInfo=DisplayInfo{Dsh background}"),
            (("shell", "pm", "list", "packages", "-u", "dsh.fixture"), "package:" + virtual.PAGE_APPS[0]),
            (("shell", "sha256sum", self.path), "different"),
        ):
            with self.subTest(args=args), patch.dict(self.reads, {args: value}), self.assertRaises(SystemExit):
                dnd_pages.check_target(self.apk)
        self.assertFalse(any("input" in call.args or "start" in call.args for call in self.mock.call_args_list))

    def test_release_can_still_be_verified_after_the_phone_enters_doze(self):
        self.reads[("shell", "dumpsys", "display")] = (
            "mBaseDisplayInfo=DisplayInfo{displayId 0, state DOZE_SUSPEND,}\n"
            "mBaseDisplayInfo=DisplayInfo{displayId 23, state ON,}"
        )
        self.assertEqual(virtual.states(), {0: "DOZE_SUSPEND", 23: "ON"})

    def test_first_read_of_delayed_page_must_pass_exactly_once(self):
        valid = [f"PAGE sample {index} {sample} {index * 2 + sample} ready=true"
                 for index in range(4) for sample in (1, 2)]
        self.assertEqual(dnd_pages.verify_reads(valid, 2), (8, 4.5, 8))
        for bad in (valid[:6] + valid[7:], valid + [valid[6]], valid[:6] + [valid[6].replace("true", "false"), valid[7]]):
            with self.subTest(lines=bad), self.assertRaises(SystemExit):
                dnd_pages.verify_reads(bad, 2)

    @staticmethod
    def page_receipts():
        return [f"dndPage={orientation} {index} 78 true true {flags}"
                for orientation in ("portrait", "landscape")
                for index, flags in enumerate(("false false", "true true", "true true", "true true"))]

    def test_every_direction_needs_exact_titles_bodies_and_fallback_images(self):
        def verify(lines):
            with redirect_stdout(io.StringIO()):
                dnd_pages.verify_decoded("\n".join(lines + ["OK (1 test)"]), ("portrait", "landscape"))

        pages = self.page_receipts()
        verify(pages)
        for wrong in (pages[:-1], pages + [pages[0]], pages[:4] * 2,
                      [pages[0].replace("false false", "true true")] + pages[1:],
                      pages[:-1] + [pages[-1].replace("true true true true", "true false true true")],
                      pages[:-1] + [pages[-1].replace("true true true true", "false true true true")],
                      pages[:-1] + [pages[-1].replace("true true true true", "true true true false")]):
            with self.subTest(wrong=wrong), self.assertRaises(SystemExit):
                verify(wrong)

    def test_both_directions_share_one_install_and_check_idle_again_before_switching(self):
        for interrupted in (True, False):
            installed, captures, decoded = [], [], []

            def adb(*args, **options):
                if args[0] == "install":
                    installed.append(Path(args[-1]).stem)
                    return "Success"
                if args[:3] == ("shell", "pm", "list"):
                    return "package:" + args[-1] + " uid:11355"
                if args[:2] == ("shell", "-T"):
                    captures.append(args[6])
                    samples = [f"PAGE sample {i} {n} 8 ready=true" for i in range(4) for n in (1, 2)]
                    return "\n".join(samples + ["PAGE released 7", "PAGE complete"])
                self.assertEqual(args[:3], ("shell", "am", "instrument"))
                decoded.append(True)
                return "\n".join(self.page_receipts() + ["OK (1 test)"])

            with patch.object(dnd_pages, "check_target", return_value=self.path), patch.object(run_dnd, "verify_apks"), \
                    patch.object(run_dnd, "isolated_device", return_value=nullcontext(adb)), \
                    patch.object(virtual, "installed_path", return_value="/fixture"), \
                    patch.object(virtual, "states", return_value={0: "ON"}), patch.object(virtual, "remove") as remove, \
                    patch.object(dnd_pages, "check_idle", side_effect=[None, SystemExit("busy") if interrupted else None]), \
                    redirect_stdout(io.StringIO()):
                if interrupted:
                    with self.assertRaisesRegex(SystemExit, "busy"):
                        dnd_pages.read_pages(self.apk, self.apk.parent, "both", 2)
                else:
                    dnd_pages.read_pages(self.apk, self.apk.parent, "both", 2)
            self.assertEqual(installed, list(virtual.PAGE_APPS))
            self.assertEqual(captures, ["portrait"] if interrupted else ["portrait", "landscape"])
            self.assertEqual(decoded, [] if interrupted else [True])
            self.assertEqual([call.args[0] for call in remove.call_args_list], installed[::-1])

    def test_failed_page_setup_only_removes_fixtures_it_installed(self):
        installs = []

        def adb(*args, **options):
            if args[0] == "install":
                self.assertIn("-R", args)
                installs.append(Path(args[-1]).stem)
                return "Success" if len(installs) < 3 else "Failure"
            return "package:" + args[-1] + " uid:11355"

        with patch.object(dnd_pages, "check_target", return_value=self.path), patch.object(run_dnd, "verify_apks"), \
                patch.object(run_dnd, "isolated_device", return_value=nullcontext(adb)), \
                patch.object(virtual, "remove") as remove, self.assertRaises(SystemExit):
            dnd_pages.read_pages(self.apk, self.apk.parent, "portrait", 3)
        self.assertEqual(installs, list(virtual.PAGE_APPS[:3]))
        self.assertEqual([call.args[0] for call in remove.call_args_list], installs[:2][::-1])

    def test_never_opens_a_connection_to_a_phone(self):
        for serial in ("", "phone", "emulator-bad"):
            with patch.dict(os.environ, ANDROID_SERIAL=serial), self.assertRaises(SystemExit):
                virtual.check_device(self.apk)
        self.mock.assert_not_called()

    @patch.dict(os.environ, ANDROID_SERIAL="emulator-5554")
    def test_guards_against_another_avd_credentials_or_the_wrong_build(self):
        self.assertEqual(virtual.check_device(self.apk), self.path)
        for args, value in (
            (("emu", "avd", "name"), "other\nOK"),
            (("shell", "getprop", "ro.kernel.qemu"), "0"),
            (("shell", "locksettings", "get-disabled"), "true"),
            (("shell", "dumpsys", "window", "policy"), "secure=true\nshowing=false"),
            (("shell", "dumpsys", "window", "policy"), "secure=false\nshowing=true"),
            (("shell", "pm", "list", "packages", "-u", "dsh.fixture"), "package:" + virtual.APPS[1]),
            (("shell", "sha256sum", self.path), "bad"),
        ):
            with self.subTest(args=args), patch.dict(self.reads, {args: value}), self.assertRaises(SystemExit):
                virtual.check_device(self.apk)

    def test_window_replacement_stays_on_the_owned_synthetic_task(self):
        primary = [(0, virtual.EDITOR, "2"), (0, virtual.SINGLE, "1")]
        original = primary + [(7, virtual.NOTES, "3")]
        window = ("Window #11 Window{abc u0 dsh.fixture.notes/dsh.fixture.SampleActivity}\n"
                  "    mDrawState=HAS_DRAWN\n    isOnScreen=true")
        with patch.object(virtual, "states", return_value={0: "ON", 7: "ON"}), \
                patch.object(virtual, "sample_tasks", return_value=original) as tasks, \
                patch.object(virtual, "shell") as shell:
            for display in (0, 8):
                with self.assertRaises(SystemExit):
                    virtual.checkpoint("replace", display, primary)
            tasks.return_value = original + [(7, virtual.EDITOR, "4")]
            with self.assertRaises(SystemExit):
                virtual.checkpoint("replace", 7, primary)
            tasks.return_value = original
            shell.assert_not_called()
            new = window.replace("abc", "def")
            shell.side_effect = [window, "Status: ok", new + "\nSplash Screen dsh.fixture.notes EXITING", new, new]
            virtual.checkpoint("replace", 7, primary)
            self.assertEqual(shell.call_args_list[1].args, ("am", "start", "-W", "--display", "7",
                             "--activity-clear-task", "--activity-no-animation", "-n",
                             virtual.NOTES + "/dsh.fixture.SampleActivity"))

    def test_two_instances_of_the_same_app_are_kept_on_separate_displays(self):
        def entry(app, task):
            return f" * Hist  #0: ActivityRecord{{ u0 {app}/dsh.fixture.SampleActivity t{task}}}"

        dump = "\n".join(["Display #7", entry(virtual.EDITOR, 4), entry(virtual.NOTES, 3),
                          "Display #0", entry(virtual.EDITOR, 2), entry(virtual.SINGLE, 1)])
        primary = [(0, virtual.EDITOR, "2"), (0, virtual.SINGLE, "1")]
        self.reads[("shell", "dumpsys", "window", "policy")] = "secure=false\nshowing=true"
        activities = ("shell", "dumpsys", "activity", "activities")
        self.reads[activities] = dump
        with patch.object(virtual, "states", return_value={0: "OFF", 7: "ON"}), redirect_stdout(io.StringIO()):
            virtual.checkpoint("editor", 7, primary)
            self.reads[activities] = dump.replace(" t2}", " t6}")
            with self.assertRaisesRegex(SystemExit, "primary task"):
                virtual.checkpoint("editor", 7, primary)
            self.reads[activities] = dump.replace("Display #7", "Display #8")
            with self.assertRaisesRegex(SystemExit, "third display"):
                virtual.checkpoint("editor", 7, primary)

    @patch.dict(os.environ, ANDROID_SERIAL="emulator-5554")
    def test_only_our_test_apps_are_removed_on_failure(self):
        for failed_install in (True, False):
            removed = []

            def fake_adb(*args):
                if args[0] == "install":
                    self.assertIn("-R", args)
                    if failed_install and args[-1].endswith(virtual.APPS[1] + ".apk"):
                        raise subprocess.CalledProcessError(1, ["adb", "install"])
                    return "Success"
                if args[0] == "uninstall":
                    removed.append(args[1])
                    return "Success"
                return self.reads[args]

            self.mock.side_effect = fake_adb
            with patch("sys.argv", ["run.py", "--apk", str(self.apk)]), patch.object(virtual, "build"), \
                    patch.object(virtual, "verify_peer", side_effect=SystemExit("incomplete")), \
                    self.assertRaises(subprocess.CalledProcessError if failed_install else SystemExit):
                virtual.main()
            self.assertEqual(removed, [virtual.APPS[0]] if failed_install else list(reversed(virtual.APPS)))
