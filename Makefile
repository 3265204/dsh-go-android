.PHONY: test setup-flutter analyze-flutter test-flutter test-android test-i18n test-dnd

FLUTTER ?= flutter
export FLUTTER

test: test-i18n test-flutter
	$(MAKE) test-android

test-i18n: i18n-check
	python3 -B -m unittest discover -s test/tool -p 'test_i18n*.py'

setup-flutter: i18n-prepare
	cd src/flutter && "$(FLUTTER)" pub get $(PUB_GET_ARGS)

analyze-flutter: setup-flutter
	cd src/flutter && "$(FLUTTER)" analyze --no-pub

test-flutter: setup-flutter
	cd src/flutter && "$(FLUTTER)" test --no-pub ../../test/flutter

test-dnd:
	python3 test/tool/run_dnd.py

test-android:
	@if [ ! -f src/flutter/.dart_tool/package_config.json ] || \
	    [ ! -f src/flutter/.flutter-plugins-dependencies ] || \
	    [ ! -f src/flutter/build/l10n/package/pubspec.yaml ]; then \
		$(MAKE) setup-flutter; \
	fi
	cd src/flutter/android && ./gradlew $(GRADLE_ARGS) -Ptarget-platform=android-arm64 :app:testArm64DebugUnitTest

.PHONY: i18n i18n-prepare i18n-check

i18n:
	python3 src/flutter/tool/l10n_merge.py

i18n-prepare:
	python3 src/flutter/tool/l10n_merge.py --no-gen

i18n-check:
	python3 src/flutter/tool/l10n_merge.py --check
	python3 src/flutter/tool/check_android_strings.py
