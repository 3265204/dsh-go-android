import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/ui/common/duration_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('duration formatting retains thresholds in both languages', () {
    final previous = AppLocale.current;
    addTearDown(() => AppLocale.use(previous));
    for (final locale in AppLocale.supported) {
      AppLocale.use(locale);
      expect(formatSpan(const Duration(milliseconds: -1)), appL10n.activitySpanZero);
      expect(formatSpan(const Duration(milliseconds: 99)), appL10n.activitySpanTiny);
      expect(formatSpan(const Duration(milliseconds: 999)), appL10n.activitySpanSecondsText('1'));
      expect(formatSpan(const Duration(seconds: 65)), appL10n.activitySpanMinutesSeconds(1, '05'));
      expect(formatSpan(const Duration(minutes: 62)), appL10n.activitySpanHoursMinutes(1, '02'));
    }
  });

  test('live clock keeps zero padding and clamps negative durations', () {
    expect(formatClock(const Duration(seconds: -1)), '0:00');
    expect(formatClock(const Duration(seconds: 7)), '0:07');
    expect(formatClock(const Duration(hours: 1, minutes: 2, seconds: 5)), '1:02:05');
  });
}
