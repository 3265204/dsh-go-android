"""Small temporary catalogs exercise validation without changing the checkout."""
from contextlib import redirect_stdout
from io import StringIO
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from src.flutter.tool import check_android_strings, l10n_merge


class LocalizationChecks(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)

    def android(self, en, zh):
        for folder, content in (("values", en), ("values-zh", zh)):
            directory = self.root / folder
            directory.mkdir(exist_ok=True)
            (directory / "strings.xml").write_text(f"<resources>{content}</resources>", encoding="utf-8")
        return check_android_strings.check(self.root)

    def test_arguments_can_repeat_or_change_order(self):
        en = '<string name="file">%1$s %2$d (%1$s)</string><string name="id" translatable="false">DSH</string>'
        zh = '<string name="file">%2$d 个 %1$s</string>'
        self.assertEqual(self.android(en, zh), 1)
        for bad in [zh.replace("%2$d", "%2$s"), zh.replace("%2$d", ""), zh.replace("%1$s", "%3$s")]:
            with self.assertRaisesRegex(ValueError, "placeholders differ"):
                self.android(en, bad)

    def test_locale_specific_plural_may_omit_but_not_change_an_argument(self):
        en = ('<plurals name="files"><item quantity="one">One file</item>'
              '<item quantity="other">%1$d files</item></plurals>')
        zh = '<plurals name="files"><item quantity="other">%1$d 个文件</item></plurals>'
        self.assertEqual(self.android(en, zh), 1)
        with self.assertRaisesRegex(ValueError, "placeholders differ"):
            self.android(en.replace("One", "%1$s"), zh)
        with self.assertRaisesRegex(ValueError, "plural missing other"):
            self.android(en, zh.replace("other", "one"))

    def test_duplicate_missing_and_empty_android_translations(self):
        en = '<string name="file">File</string>'
        zh = '<string name="file">文件</string>'
        for bad, message in [(zh + zh, "duplicate resource"), (zh.replace("文件", " "), "empty translation"),
                             (zh.replace("file", "other"), "file missing in values-zh")]:
            with self.assertRaisesRegex(ValueError, message):
                self.android(en, bad)

    def test_check_merged_reports_stale_output_without_rewriting(self):
        parts = self.root / "parts"
        parts.mkdir()
        for locale, value in [("en", "File"), ("zh", "文件")]:
            (parts / f"files_{locale}.arb").write_text('{"file": "' + value + '"}', encoding="utf-8")
        with patch.object(l10n_merge, "L10N", str(self.root)), patch.object(l10n_merge, "PARTS", str(parts)):
            output = StringIO()
            with redirect_stdout(output):
                self.assertEqual(l10n_merge.main(["--no-gen"]), 0)
                self.assertEqual(l10n_merge.main(["--check-merged"]), 0)
                stale = self.root / "app_en.arb"
                stale.write_text("{}", encoding="utf-8")
                self.assertEqual(l10n_merge.main(["--check-merged"]), 1)
            self.assertIn("app_en.arb is stale", output.getvalue())
            self.assertEqual(stale.read_text(encoding="utf-8"), "{}")
