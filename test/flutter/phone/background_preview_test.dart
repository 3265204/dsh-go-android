import 'dart:async';

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/phone/phone_channel.dart';
import 'package:dsh_app/ui/common/app_dialog.dart';
import 'package:dsh_app/ui/phone/background_preview.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _events = EventChannel('dsh/test/background_preview');
const _methods = MethodChannel('dsh/test/background_preview');

class _PreviewHarness {
  _PreviewHarness(this.tester);
  final WidgetTester tester;
  final enabled = ValueNotifier(true);
  final calls = <String>[];
  final arguments = <Object?>[];
  Completer<void>? cancellation;

  Future<void> event(String state, int generation, int sequence, {int taskId = 18}) async {
    final data = _events.codec.encodeSuccessEnvelope({
      'taskId': taskId,
      'generation': generation,
      'sequence': sequence,
      'state': state,
    });
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(_events.name, data, null);
    await tester.pump();
  }

  Future<void> open() async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_methods, (call) async {
      arguments.add(call.arguments);
      calls.add(call.method);
      if (call.method == 'cancel') await cancellation?.future;
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(_methods, null);
      enabled.dispose();
    });
    final channel = PhoneChannel(preview: _events);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        locale: AppLocale.zhCN,
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => unawaited(
                showAppDialog<void>(
                  context: context,
                  builder: (_) => ValueListenableBuilder(
                    valueListenable: enabled,
                    builder: (_, value, _) =>
                        PhoneBackgroundPreviewDialog(channel: channel, taskId: 18, enabled: value),
                  ),
                ),
              ),
              child: const Text('Open test preview'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open test preview'));
    await tester.pumpAndSettle();
  }

  Future<void> close() async {
    await tester.tap(find.text(appL10n.commonClose));
    await tester.pumpAndSettle();
    expect(arguments, everyElement({'taskId': 18}));
  }
}

void main() {
  testWidgets('losing eligibility ends the preview instead of waiting for new frames', (tester) async {
    final preview = _PreviewHarness(tester);
    await preview.open();
    expect(preview.calls, ['listen']);
    expect(find.text(appL10n.phonePreviewWaiting), findsOneWidget);

    preview.enabled.value = false;
    await tester.pumpAndSettle();
    expect(preview.calls, ['listen', 'cancel']);
    expect(find.text(appL10n.phonePreviewOff), findsOneWidget);
    expect(find.text(appL10n.phonePreviewWaiting), findsNothing);

    await preview.close();
    expect(preview.calls, ['listen', 'cancel']);
  });

  testWidgets('resume waits for native cancellation and coalesces rapid visibility changes', (tester) async {
    final preview = _PreviewHarness(tester);
    await preview.open();
    preview.cancellation = Completer<void>();
    for (var i = 0; i < 20; i++) {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    }
    expect(preview.calls, ['listen', 'cancel']);
    preview.cancellation!.complete();
    await tester.pumpAndSettle();
    expect(preview.calls, ['listen', 'cancel', 'listen']);
    await preview.close();
    expect(preview.calls, ['listen', 'cancel', 'listen', 'cancel']);
  });

  testWidgets('late, duplicate and other-task messages cannot clear a protected frame', (tester) async {
    final preview = _PreviewHarness(tester);
    await preview.open();
    await preview.event('protected', 2, 3);
    await preview.event('waiting', 1, 99);
    await preview.event('waiting', 2, 3);
    await preview.event('waiting', 2, 4, taskId: 19);
    expect(find.text(appL10n.phonePreviewUnavailable), findsOneWidget);
    await preview.event('waiting', 3, 0);
    expect(find.text(appL10n.phonePreviewWaiting), findsOneWidget);
    await preview.close();
  });

  testWidgets('stream shutdown moves the viewer out of a permanent wait, without opening a new stream', (tester) async {
    final preview = _PreviewHarness(tester);
    await preview.open();
    expect(preview.calls, ['listen']);
    expect(find.text(appL10n.phonePreviewWaiting), findsOneWidget);

    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(_events.name, null, null);
    await tester.pumpAndSettle();
    expect(preview.calls, ['listen', 'cancel']);
    expect(find.text(appL10n.phonePreviewUnavailable), findsOneWidget);
    expect(find.text(appL10n.phonePreviewWaiting), findsNothing);

    await preview.close();
    expect(preview.calls, ['listen', 'cancel']);
  });
}
