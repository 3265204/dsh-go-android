import 'dart:async';

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/phone/phone_state.dart';
import 'package:dsh_app/ui/phone/dnd_mode_page.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _methods = MethodChannel('test/dnd/actions');
const _events = EventChannel('test/dnd/status');
const _a11y = {'enabled': true, 'serviceConnected': true};

Map<String, Object> _status({String mode = 'shizuku', bool ready = false, int revision = 1}) => {
  'statusRevision': revision,
  'enabled': true,
  'a11y': _a11y,
  'background': {
    'androidOk': true,
    'shizuku': {'provider': 'shizuku', 'installed': true, 'running': true, 'granted': true},
    'privileged': {
      'v': 1,
      'mode': mode,
      'ready': ready,
      'supportedModes': ['off', 'shizuku', 'sui', 'root', 'adb'],
    },
    'preview': {'v': 1, 'enabled': false},
    'viewport': {'v': 1, 'preset': 'portrait'},
    'parallelism': {'v': 1, 'configuredLimit': 2, 'effectiveLimit': 1, 'heldSlots': 0, 'reason': 'transportSerial'},
  },
};

void main() {
  late List<MethodCall> calls;
  late Future<Object?> Function(MethodCall) respond;

  Future<void> open(WidgetTester tester, {String mode = 'shizuku'}) async {
    calls = [];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(MethodChannel(_events.name), (_) async => null);
    messenger.setMockMethodCallHandler(_methods, (call) async {
      if (call.method == 'accessibilityStatus') return _a11y;
      calls.add(call);
      return respond(call);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          phoneSettingsObservingProvider.overrideWithValue(null),
          phoneChannelProvider.overrideWithValue(PhoneChannel(methods: _methods, events: _events)),
          phoneProvider.overrideWithBuild(
            (_, _) => PhoneState(
              loaded: true,
              status: PhoneStatus.fromMap(_status(mode: mode)),
              policies: PhonePolicies.fromMap({'pauseBackgroundOnScreenOff': true}),
            ),
          ),
        ],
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
    expect(calls, isEmpty, reason: 'opening the page cannot connect or change a setting');
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  final retry = find.widgetWithText(FilledButton, appL10n.phoneDndReconnect);
  final close = find.widgetWithText(TextButton, appL10n.commonClose);

  testWidgets('reconnect stays busy until the native status arrives and confirms exactly once', (tester) async {
    final status = Completer<Object?>();
    respond = (call) async => call.method == 'status' ? await status.future : {'ok': true};
    await open(tester);
    await tap(tester, retry);
    expect(calls.map((call) => call.method), ['setBackgroundMode', 'status']);
    expect(calls.first.arguments, {'mode': 'shizuku'});
    expect(tester.widget<FilledButton>(retry).onPressed, isNull);
    expect(find.text(appL10n.phoneDndEnabled), findsNothing);
    status.complete(_status(ready: true));
    await tester.pumpAndSettle();
    expect(find.text(appL10n.phoneDndUsing('Shizuku')), findsOneWidget);
    expect(find.text(appL10n.phoneDndEnabled), findsOneWidget);
    expect(calls, hasLength(2));
  });

  testWidgets('close supersedes a pending reconnect and ignores its late error', (tester) async {
    final reconnect = Completer<Object?>();
    var revision = 0;
    respond = (call) async {
      if (call.method == 'status') return _status(mode: 'off', revision: ++revision);
      if ((call.arguments as Map)['mode'] == 'off') return {'ok': true};
      return reconnect.future;
    };
    await open(tester);
    await tap(tester, retry);
    await tap(tester, close);
    expect(find.text(appL10n.phoneDndDisabled), findsOneWidget);
    reconnect.complete({'ok': false, 'reason': 'old attempt'});
    await tester.pumpAndSettle();
    expect(find.text('old attempt'), findsNothing);
    expect(find.text(appL10n.phoneDndEnabled), findsNothing);
    expect(calls.where((c) => c.method == 'setBackgroundMode'), hasLength(2));
  });

  testWidgets('rapid close taps dispatch once and a conflicting readback never reports off', (tester) async {
    final closing = Completer<Object?>();
    respond = (call) async => call.method == 'status' ? _status(ready: true) : await closing.future;
    await open(tester);
    await tap(tester, close);
    await tap(tester, close);
    closing.complete({'ok': true});
    await tester.pumpAndSettle();
    expect(calls.map((c) => c.method), ['setBackgroundMode', 'status']);
    expect(find.text(appL10n.phoneDndDisabled), findsNothing);
    expect(find.text(appL10n.phoneDndUsing('Shizuku')), findsOneWidget);
    expect(tester.widget<TextButton>(close).onPressed, isNotNull);
  });

  testWidgets('a failed close can be retried and a successful close clears the old error', (tester) async {
    var attempts = 0;
    respond = (call) async {
      if (call.method == 'status') return _status(mode: attempts == 1 ? 'shizuku' : 'off', revision: attempts);
      return ++attempts == 1 ? {'ok': false, 'reason': 'try again'} : {'ok': true};
    };
    await open(tester);
    await tap(tester, close);
    expect(find.text('try again'), findsOneWidget);
    await tap(tester, close);
    expect(find.text('try again'), findsNothing);
    expect(find.text(appL10n.phoneDndDisabled), findsOneWidget);
  });

  testWidgets('a transport failure hides stale connectivity and a retry only reads status', (tester) async {
    var reads = 0;
    respond = (call) async {
      if (call.method == 'setBackgroundMode') return {'ok': true};
      if (++reads == 2) throw PlatformException(code: 'unavailable');
      return _status(ready: reads == 1, revision: reads);
    };
    await open(tester);
    await tap(tester, retry);
    expect(find.text(appL10n.phoneDndUsing('Shizuku')), findsOneWidget);
    await tap(tester, close);
    expect(find.text(appL10n.phoneDndUsing('Shizuku')), findsNothing);
    expect(find.text(appL10n.phoneDndDisabled), findsNothing);
    await tap(tester, find.byKey(const ValueKey('phone-dnd-status-retry')));
    expect(retry, findsOneWidget);
    expect(calls.map((c) => c.method), ['setBackgroundMode', 'status', 'setBackgroundMode', 'status', 'status']);
  });

  testWidgets('lock-screen continuation is automatic even with an old pause preference', (tester) async {
    await open(tester);
    expect(find.text(appL10n.phoneDndLockedTitle), findsOneWidget);
    expect(find.text(appL10n.phoneDndLockedDescription), findsOneWidget);
    expect(find.byKey(const ValueKey('phone-screen-off-switch')), findsNothing);
    expect(find.byKey(const ValueKey('phone-screen-off-retry')), findsNothing);
    await tap(tester, find.text(appL10n.phoneDndLockedTitle));
    expect(calls, isEmpty);
  });

  testWidgets('pairing requires a valid optional port and cancellation sends no command', (tester) async {
    await open(tester, mode: 'adb');
    await tap(tester, find.text(appL10n.phoneDndPairingHelp));
    await tap(tester, find.text(appL10n.phoneDndManualEntry));
    final submit = find.widgetWithText(FilledButton, appL10n.phoneDndPair);
    final fields = find.byType(TextField);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.enterText(fields.first, '0' * 6);
    await tester.pumpAndSettle();
    for (final port in ['', '0', '1', '65535', '65536', '99999', '']) {
      await tester.enterText(fields.last, port);
      await tester.pumpAndSettle();
      final valid = const ['', '1', '65535'].contains(port);
      expect(tester.widget<FilledButton>(submit).onPressed != null, valid, reason: 'port $port');
    }
    await tap(tester, find.text(appL10n.commonCancel));
    expect(calls, isEmpty);
  });

  testWidgets('a stalled confirmation allows a read-only retry and its late reply is ignored', (tester) async {
    final stalled = Completer<Object?>();
    var reads = 0;
    respond = (call) async {
      if (call.method == 'setBackgroundMode') return {'ok': true};
      if (++reads == 1) return stalled.future;
      return _status(ready: true, revision: 3);
    };
    await open(tester);
    await tap(tester, retry);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const ValueKey('phone-dnd-status-retry')));
    stalled.complete(_status(mode: 'off', revision: 4));
    await tester.pumpAndSettle();
    expect(find.text(appL10n.phoneDndUsing('Shizuku')), findsOneWidget);
    expect(calls.map((call) => call.method), ['setBackgroundMode', 'status', 'status']);
  });

  testWidgets('missing connection state cannot acknowledge closing a modern channel', (tester) async {
    respond = (call) async => call.method == 'status' ? {'statusRevision': 2, 'enabled': true} : {'ok': true};
    await open(tester);
    await tap(tester, close);
    expect(find.text(appL10n.phoneDndDisabled), findsNothing);
    expect(find.byKey(const ValueKey('phone-dnd-status-retry')), findsOneWidget);
  });

  testWidgets('a newer status can confirm a pending selection without a second write', (tester) async {
    final slow = Completer<Object?>();
    var reads = 0;
    respond = (call) async {
      if (call.method == 'setBackgroundMode') return {'ok': true};
      return ++reads == 1 ? await slow.future : _status(ready: true, revision: 3);
    };
    await open(tester);
    final scope = ProviderScope.containerOf(tester.element(find.byType(PhoneDndPage)), listen: false);
    final controller = scope.read(phoneProvider.notifier);
    final selecting = controller.setPrivilegedMode(PhonePrivilegedMode.shizuku);
    await tester.pump();
    expect(await controller.refreshStatus(), isTrue);
    slow.complete(_status(mode: 'off', revision: 2));
    expect((await selecting).ok, isTrue);
    await tester.pumpAndSettle();
    expect(find.text(appL10n.phoneDndUsing('Shizuku')), findsOneWidget);
    expect(calls.where((c) => c.method == 'setBackgroundMode'), hasLength(1));
  });

  testWidgets('a successful reply cannot confirm conflicting settings or a disconnected transport', (tester) async {
    var revision = 1;
    respond = (call) async {
      if (call.method == 'status') return _status(revision: ++revision);
      if (call.method == 'setBackgroundPreview') return true;
      return {'ok': true};
    };
    await open(tester);
    final scope = ProviderScope.containerOf(tester.element(find.byType(PhoneDndPage)), listen: false);
    final controller = scope.read(phoneProvider.notifier);
    expect((await controller.setBackgroundViewport(PhoneBackgroundViewport.landscape)).ok, isFalse);
    expect((await controller.setBackgroundParallelLimit(3)).ok, isFalse);
    expect(await controller.setBackgroundPreview(true), isFalse);
    expect((await controller.adbConnect()).ok, isFalse);
    expect((await controller.adbPair('0' * 6)).ok, isFalse);
    expect((await controller.setPrivilegedMode(PhonePrivilegedMode.shizuku)).ok, isFalse);
    expect(calls.where((c) => c.method == 'status'), hasLength(6));
  });

  testWidgets('missing preview and keep fields are never confirmation that either was disabled', (tester) async {
    var revision = 1;
    respond = (call) async {
      if (call.method == 'setBackgroundPreview') return true;
      if (call.method != 'status') return {'ok': true};
      final reply = _status(revision: ++revision);
      (reply['background'] as Map)['preview'] = {'v': 1};
      return reply;
    };
    await open(tester);
    final scope = ProviderScope.containerOf(tester.element(find.byType(PhoneDndPage)), listen: false);
    final controller = scope.read(phoneProvider.notifier);
    final keep = await controller.setBackgroundKeep(PhonePrivilegedMode.shizuku, false);
    final preview = await controller.setBackgroundPreview(false);
    expect([keep.ok, preview], [false, false]);
  });
}
