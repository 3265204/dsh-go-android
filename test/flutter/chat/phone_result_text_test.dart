import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/ui/chat/tool_view.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saved phone results still display in both languages without pointing to a removed setting', () {
    final previous = AppLocale.current;
    addTearDown(() => AppLocale.use(previous));
    DshPhoneResult fromHistory(String code, {bool scheduled = false}) => DshPhoneResult.fromJson({
      'status': scheduled ? 'succeeded' : 'failed',
      'effect': scheduled ? 'reminder_scheduled' : 'none',
      'evidence': 'unknown',
      'dispatched': scheduled,
      'code': code,
      'message': 'old host message',
    });
    final reminder = fromHistory('reminder_scheduled', scheduled: true);
    final unavailable = fromHistory('native_unavailable');
    final unsupported = fromHistory('unsupported');
    expect(unsupported.isFault, isFalse);
    expect(unavailable.isFault, isTrue);
    for (final locale in AppLocale.supported) {
      AppLocale.use(locale);
      expect(reminder.word, appL10n.phoneReminderSet);
      expect(reminder.sentence, appL10n.phoneActionResultReminder);
      expect(unsupported.word, appL10n.phoneActionNotSupported);
      expect(unsupported.sentence, appL10n.phoneActionResultUnsupported);
      expect(unavailable.sentence, appL10n.phoneActionResultUnavailable);
      expect(unavailable.sentence, isNot(contains('→')));
    }
  });
}
