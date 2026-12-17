import 'package:dsh_app/phone/phone_channel.dart';
import 'package:dsh_app/ui/phone/paused_phone_tasks.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const first = PhoneTaskStatus(id: 2, active: true, paused: true, app: 'A');
  const second = PhoneTaskStatus(id: 4, active: true, paused: true, app: 'B');

  Widget screen(PhoneStatus status, {ValueChanged<int>? resume, ValueChanged<int>? stop}) => MaterialApp(
    theme: buildLightTheme(),
    home: Scaffold(
      body: SingleChildScrollView(
        child: SizedBox(
          width: 320,
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
            child: PausedPhoneTasks(status: status, onContinue: resume, onStop: stop),
          ),
        ),
      ),
    ),
  );

  testWidgets('paused task controls target each physical task, not just the notification selection', (tester) async {
    final resumed = <int>[];
    final stopped = <int>[];
    const status = PhoneStatus(
      taskProtocol: 1,
      task: first,
      tasks: [
        first,
        second,
        PhoneTaskStatus(id: 5, active: true),
        PhoneTaskStatus(id: 6, stopped: true, paused: true),
        PhoneTaskStatus(id: 7, active: true, paused: true, finishing: true),
        PhoneTaskStatus(active: true, paused: true),
      ],
    );
    await tester.pumpWidget(screen(status, resume: resumed.add, stop: stopped.add));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('phone-continue-2')), findsOneWidget);
    for (final id in ['5', '6', '7', 'null']) {
      expect(find.byKey(ValueKey('phone-continue-$id')), findsNothing);
    }
    await tester.tap(find.byKey(const ValueKey('phone-continue-4')));
    await tester.tap(find.byKey(const ValueKey('phone-paused-stop-2')));
    expect(resumed, [4]);
    expect(stopped, [2]);
    await tester.pumpWidget(screen(const PhoneStatus(taskProtocol: 1, task: first, tasks: [second])));
    expect(find.byKey(const ValueKey('phone-continue-2')), findsNothing);
  });

  testWidgets('legacy paused task is stoppable while continuing is unavailable', (tester) async {
    final stopped = <int>[];
    await tester.pumpWidget(screen(const PhoneStatus(task: first), stop: stopped.add));
    final button = find.descendant(
      of: find.byKey(const ValueKey('phone-continue-2')),
      matching: find.byType(FilledButton),
    );
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('phone-paused-stop-2')));
    expect(stopped, [2]);
  });
}
