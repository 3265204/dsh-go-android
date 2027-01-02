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

  test('switching through monthly preserves stored seconds until the clock is edited', () {
    final now = DateTime.utc(2027, 1, 1, 9, 0, 10);
    final task = ScheduleTask.fromJson({
      'id': 'daily',
      'sessionId': 'session',
      'kind': 'daily',
      'time': '09:00:30',
      'timeZone': 'UTC',
    })!;
    final daily = ScheduleDraft.fromTask(task, deviceZone: 'UTC', now: now);
    final monthly = daily.withKind(RepeatKind.monthly);
    final restored = monthly.withKind(RepeatKind.daily);

    expect(restored, daily);
    expect((restored.toTiming() as DailyTiming).time, '09:00:30');
    expect(restored.nextRuns(now, count: 1), [DateTime.utc(2027, 1, 1, 9, 0, 30)]);
    expect(monthly.clock, '09:00:00');
    expect(monthly.copyWith(minute: 5).withKind(RepeatKind.daily).clock, '09:05:00');
  });
}
