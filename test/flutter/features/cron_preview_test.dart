import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/ui/features/schedule_editor/cron.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String preview(String expression) => cronPreview(tryParseCron(expression)!);

  test('steps that reset early list the actual minutes or hours in both languages', () {
    final previous = AppLocale.current;
    addTearDown(() => AppLocale.use(previous));
    for (final locale in AppLocale.supported) {
      AppLocale.use(locale);
      final day = appL10n.featuresCronEveryDay('');
      final separator = appL10n.featuresListSeparator;
      final minutes = ['0', '45'].join(separator);
      expect(preview('*/45 * * * *'), '$day ${appL10n.featuresCronHourlyMinutes(minutes)}');
      expect(preview('*/45 9 * * *'), '$day 09:00${separator}09:45');
      final times = ['00:00', '05:00', '10:00', '15:00', '20:00'].join(separator);
      expect(preview('0 */5 * * *'), '$day $times');
    }
  });

  test('evenly spaced steps retain the interval wording', () {
    expect(preview('*/15 * * * *'), appL10n.featuresCronEveryMinutes(15));
    expect(preview('0 */6 * * *'), appL10n.featuresCronEveryHours(6));
  });
}
