import 'package:dsh_app/ui/features/schedule_editor/schedule_draft.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('monthly preview agrees with saved cron when switching from a rule with seconds', () {
    final now = DateTime.utc(2027, 1, 1, 9, 0, 10);
    final daily = ScheduleDraft.initial(timeZone: 'UTC', now: now).copyWith(second: 30);
    final monthly = daily.withKind(RepeatKind.monthly);
    final saved = monthly.toTiming() as CronTiming;
    final reloaded = monthly.copyWith(kind: RepeatKind.cron, expression: saved.expression);

    expect(saved.expression, '0 9 1 * *');
    expect(monthly.clockLabel, '09:00');
    expect(monthly.nextRuns(now, count: 1), [DateTime.utc(2027, 2, 1, 9)]);
    expect(monthly.nextRuns(now), reloaded.nextRuns(now));
    expect(daily.withKind(RepeatKind.weekly).clockLabel, '09:00:30');
  });
}
