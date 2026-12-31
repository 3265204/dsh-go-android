"""Exercise device selection and cleanup with a fake adb only."""

from contextlib import redirect_stdout
import io
import os
import subprocess
import unittest
from unittest.mock import patch

import run_dnd


class DndRunnerTest(unittest.TestCase):
    def setUp(self):
        self.devices = "selected\tdevice\nother\tunauthorized\n"
        self.packages = ""
        self.fail_install = False
        self.ocr_ok = True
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
        elif args[:3] == ["shell", "am", "instrument"]:
            if self.ocr_ok is None:
                raise subprocess.TimeoutExpired(command, 90, output=b"dndStage=720_dark_16/acquire")
            output = "OK (1 test)\n" + "\n".join(
                f"dndOcr={width}_{theme}_{size} 45 {int(self.ocr_ok)}"
                for width in (720, 1600) for theme in ("light", "dark") for size in (16, 22, 42)
            )
        elif args[:3] == ["shell", "am", "start"]:
            output = "Status: ok"
        elif args[0] == "exec-out":
            output = '{"ok":true}'
        return subprocess.CompletedProcess(command, 0, output, "")

    def check(self, *, ocr_only=False, rounds=1):
        with patch.dict(os.environ, ANDROID_SERIAL=""), patch("subprocess.check_output", return_value=self.devices), \
                patch("subprocess.run", side_effect=self.fake_adb), redirect_stdout(io.StringIO()):
            run_dnd.check_device(ocr_only=ocr_only, rounds=rounds)

    def test_timeout_reports_the_last_fixture_stage_and_cleans_up(self):
        self.ocr_ok = None
        with self.assertRaisesRegex(SystemExit, "720_dark_16/acquire"):
            self.check()
        self.assertEqual(self.calls[-2:], [["uninstall", run_dnd.TEST_PACKAGE], ["uninstall", run_dnd.PACKAGE]])

    def test_screenshots_only_do_not_open_the_activity(self):
        self.check(ocr_only=True, rounds=3)
        self.assertEqual(sum(a[:3] == ["shell", "am", "instrument"] for a in self.calls), 3)
        self.assertEqual(sum(a[0] == "install" for a in self.calls), 2)
        self.assertFalse(any(a[:3] == ["shell", "am", "start"] for a in self.calls))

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
