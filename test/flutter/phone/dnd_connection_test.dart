import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/phone/phone_state.dart';
import 'package:dsh_app/ui/phone/dnd_mode_page.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Phone extends PhoneController {
  int retries = 0;

  PhoneStatus _status({bool ready = false, bool preview = false, List<PhoneTaskStatus> tasks = const []}) =>
      PhoneStatus(
        enabled: true,
        tasks: tasks,
        a11y: const PhoneA11yStatus(enabled: true, serviceConnected: true),
        background: PhoneBackgroundStatus(
          mode: PhoneBackgroundMode.shizuku,
          androidOk: true,
          ready: ready,
          previewVersion: 1,
          previewEnabled: preview,
          reason: ready ? null : 'Background service not connected',
          shizuku: const ShizukuStatus(installed: true, running: true, granted: true),
        ),
      );

  @override
  PhoneState build() => PhoneState(loaded: true, disclosureAccepted: true, status: _status());

  @override
  Future<bool> refreshStatus() async => true;

  void disconnect() => state = state.copyWith(status: _status());

  void setPreviewStatus({required bool ready, List<PhoneTaskStatus> tasks = const []}) {
    state = state.copyWith(
      status: _status(ready: ready, preview: true, tasks: tasks),
    );
  }

  @override
  Future<PhoneResult> setPrivilegedMode(PhonePrivilegedMode mode) async {
    expect(mode, PhonePrivilegedMode.shizuku);
    retries++;
    if (retries == 1) throw StateError('Disconnected during retry');
    state = state.copyWith(status: _status(ready: retries == 3));
    return const PhoneResult(true);
  }
}

void main() {
  testWidgets('an authorized but disconnected channel is selected, not in use, until retry connects', (tester) async {
    final phone = _Phone();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [phoneProvider.overrideWith(() => phone), phoneSettingsObservingProvider.overrideWithValue(null)],
        child: MaterialApp(
          theme: buildLightTheme(),
          locale: AppLocale.zhCN,
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: const PhoneDndPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final selected = find.text(appL10n.phoneDndSelected('Shizuku'));
    final connected = find.text(appL10n.phoneDndUsing('Shizuku'));
    final retry = find.widgetWithText(FilledButton, appL10n.phoneDndReconnect);
    expect(selected, findsOneWidget);
    expect(connected, findsNothing);
    expect(find.text(appL10n.phoneDndShizukuDisconnected), findsOneWidget);
    expect(phone.retries, 0);

    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(phone.retries, 1);
    expect(selected, findsOneWidget);
    expect(find.text(appL10n.phoneDndEnabled), findsNothing);

    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(phone.retries, 2);
    expect(selected, findsOneWidget);
    expect(find.text(appL10n.phoneDndEnabled), findsNothing);

    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(phone.retries, 3);
    expect(connected, findsOneWidget);
    expect(selected, findsNothing);
    expect(retry, findsNothing);

    phone.disconnect();
    await tester.pumpAndSettle();
    expect(connected, findsNothing);
    expect(selected, findsOneWidget);
    expect(retry, findsOneWidget);
    expect(phone.retries, 3, reason: 'a status update is not permission to reconnect');
  });

  testWidgets('preview distinguishes a disconnected screen from an idle one and lists only live background tasks', (
    tester,
  ) async {
    final phone = _Phone();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [phoneProvider.overrideWith(() => phone), phoneSettingsObservingProvider.overrideWithValue(null)],
        child: MaterialApp(
          theme: buildLightTheme(),
          locale: AppLocale.zhCN,
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: const PhoneDndPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(appL10n.phonePreviewConnectFirst), findsOneWidget);

    phone.setPreviewStatus(ready: true);
    await tester.pumpAndSettle();
    expect(find.text(appL10n.phonePreviewNoTask), findsOneWidget);
    expect(find.text(appL10n.phonePreviewConnectFirst), findsNothing);

    phone.setPreviewStatus(
      ready: true,
      tasks: const [
        PhoneTaskStatus(id: 1, active: true, backgroundSlot: false),
        PhoneTaskStatus(id: 2, active: true, backgroundSlot: true),
        PhoneTaskStatus(id: 3, active: true, backgroundSlot: true, stopped: true),
        PhoneTaskStatus(id: 4, active: true, backgroundSlot: true, finishing: true),
        PhoneTaskStatus(id: 5, active: true, backgroundSlot: true, settling: true),
        PhoneTaskStatus(id: 6, active: true, backgroundSlot: true, cleanupFailed: true),
        PhoneTaskStatus(id: 7, active: true, backgroundSlot: true, retiring: true),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('phone-preview-task-1')), findsNothing);
    expect(find.byKey(const ValueKey('phone-preview-task-2')), findsOneWidget);
    for (final id in [3, 4, 5, 6, 7]) {
      expect(find.byKey(ValueKey('phone-preview-task-$id')), findsNothing);
    }
    expect(find.text(appL10n.phonePreviewNoTask), findsNothing);
  });
}
