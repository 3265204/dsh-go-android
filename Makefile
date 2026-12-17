.PHONY: test test-flutter test-android test-i18n

test: test-i18n test-flutter test-android

test-i18n: i18n-check
	python3 -B -m unittest discover -s test/tool -p 'test_i18n*.py'

test-flutter:
	cd src/flutter && flutter test ../../test/flutter

test-android:
	cd src/flutter/android && ./gradlew :app:testX64DebugUnitTest

.PHONY: i18n i18n-check

i18n:
	python3 src/flutter/tool/l10n_merge.py

i18n-check:
	python3 src/flutter/tool/l10n_merge.py --check-merged
	python3 src/flutter/tool/check_android_strings.py
