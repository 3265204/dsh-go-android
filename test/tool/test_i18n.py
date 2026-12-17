"""Small temporary catalogs exercise validation without changing the checkout."""
from contextlib import redirect_stdout
from io import StringIO
import json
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


class FlutterCatalogChecks(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.sources = self.root / "lib/l10n"
        self.build = self.root / "build/l10n"
        self.output = self.build / "arb"
        self.topic("workspace/files", "file")

    def write(self, relative, data, *, directory=None):
        path = (directory or self.sources) / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
        return path

    def topic(self, topic, key):
        self.write(f"zh/{topic}.arb", {key: "文件"})
        self.write(f"en/{topic}.arb", {key: "File"})

    def merge(self, *args, expected=0):
        output = StringIO()
        with patch.multiple(l10n_merge, L10N=self.sources, BUILD=self.build), redirect_stdout(output):
            result = l10n_merge.main(list(args))
        self.assertEqual(result, expected, output.getvalue())
        return output.getvalue()

    def test_clean_bootstrap_creates_ignored_package_without_mutating_sources(self):
        source_files = sorted(self.sources.rglob("*.arb"))
        catalogs = {p: p.read_bytes() for p in source_files}
        self.merge("--check")
        self.assertFalse(self.build.exists())
        self.merge("--no-gen")
        package_manifest = self.build / "package/pubspec.yaml"
        self.assertEqual(package_manifest.read_bytes(), l10n_merge.PACKAGE_MANIFEST.read_bytes())
        self.assertEqual(sorted(p.name for p in self.output.glob("*.arb")), ["app_en.arb", "app_zh.arb"])
        self.assertEqual({p: p.read_bytes() for p in self.sources.rglob("*.arb")}, catalogs)

    def test_unchanged_bootstrap_keeps_generated_inputs_fresh_in_build_cache(self):
        self.merge("--no-gen")
        outputs = [p for p in self.build.rglob("*") if p.is_file()]
        created = {p: p.stat().st_mtime_ns for p in outputs}
        self.merge("--no-gen")
        self.assertEqual({p: p.stat().st_mtime_ns for p in outputs}, created)

    def test_check_merged_reports_stale_output_without_rewriting(self):
        self.merge("--no-gen")
        self.merge("--check-merged")
        stale = self.write("app_en.arb", {}, directory=self.output)
        self.assertIn("app_en.arb is stale", self.merge("--check-merged", expected=1))
        self.assertEqual(stale.read_text(encoding="utf-8"), "{}")

    def test_same_key_in_wrong_topic_and_missing_locale_are_reported_by_path(self):
        (self.sources / "en/workspace/files.arb").rename(self.sources / "en/workspace/other.arb")
        errors = self.merge("--no-gen", expected=1)
        self.assertIn("missing en/workspace/files.arb", errors)
        self.assertIn("missing zh/workspace/other.arb", errors)
        self.assertFalse(self.output.exists())

    def test_topic_and_feature_checks_detect_duplicates_across_the_tree(self):
        self.topic("chat/files", "file")
        for part in ("chat", "chat/files", "workspace/files"):
            with self.subTest(part=part):
                self.assertIn("already defined", self.merge("--part", part, expected=1))
        self.assertFalse(self.output.exists())

    def test_reorganizing_topics_keeps_outputs_and_argument_order(self):
        meta = {"placeholders": {"z": {"type": "int"}, "a": {"type": "String"}}}
        self.write("zh/chat/actions.arb", {"zLast": "{z} 个 {a}", "@zLast": meta})
        self.write("en/chat/actions.arb", {"zLast": "{a}: {z}"})
        self.merge("--no-gen")
        zh = json.loads((self.output / "app_zh.arb").read_text(encoding="utf-8"))
        self.assertEqual(list(zh), ["@@locale", "file", "zLast", "@zLast"])
        self.assertEqual(list(zh["@zLast"]["placeholders"]), ["z", "a"])
        for locale in ("en", "zh"):
            (self.sources / locale / "chat/actions.arb").rename(self.sources / locale / "workspace/preview.arb")
        self.merge("--check-merged")

    def test_mismatched_keys_placeholders_and_locale_are_rejected(self):
        for data, error in [({"other": "File"}, "has zh but no en"),
                            ({"file": "File {id}"}, "placeholders differ"),
                            ({"file": "File", "@@locale": "zh"}, "@@locale must equal"),
                            ({"file": "File", "@other": {}}, "orphan metadata")]:
            with self.subTest(data=data):
                self.write("en/workspace/files.arb", data)
                self.assertIn(error, self.merge("--check", expected=1))

    def test_optional_locales_are_explicit_and_must_be_complete(self):
        self.write("ru/workspace/files.arb", {"file": "Файл"})
        self.write("zh/workspace/._files.arb", "not a catalog")
        self.merge("--no-gen")
        self.assertFalse((self.output / "app_ru.arb").exists())
        self.merge("--locale", "ru", "--no-gen")
        self.assertTrue((self.output / "app_ru.arb").exists())
        self.merge("--check")
        self.assertIn("unselected merged catalogs", self.merge("--no-gen", expected=1))
        self.topic("chat/goals", "goal")
        self.assertIn("missing ru/chat/goals.arb", self.merge("--locale", "ru", "--check", expected=1))

    def test_obsolete_and_flat_sources_are_not_silently_ignored(self):
        for path, reason in [("parts/old_en.arb", "obsolete ARBs"),
                             ("app_zh.arb", "obsolete ARBs"),
                             ("zh/flat.arb", "expected <feature>/<topic>")]:
            with self.subTest(path=path):
                bad = self.write(path, {"old": "Old"})
                self.assertIn(reason, self.merge("--check", expected=1))
                bad.unlink()
