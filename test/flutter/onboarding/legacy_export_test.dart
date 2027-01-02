import 'dart:async';

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/ui/settings/migration_guide_tile.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _channel = MethodChannel('dsh/legacy-import');
final _oneTap = find.byKey(const ValueKey('export-dsh-data'));
final _zipOptions = find.byKey(const ValueKey('export-zip-options'));
final _send = find.byKey(const ValueKey('export-to-minnow'));
final _zip = find.byKey(const ValueKey('export-to-zip'));

class _Runtime extends LocalRuntimeController {
  _Runtime(this.calls, this.initial, this.restartFails);
  final List<String> calls;
  final RuntimeStatus initial;
  final bool restartFails;

  @override
  LocalRuntimeState build() => LocalRuntimeState(loaded: true, status: initial);

  @override
  Future<void> stop() async {
    calls.add('stop');
    state = state.copyWith(status: const RuntimeStatus(phase: RuntimePhase.installed));
  }

  @override
  Future<void> start() async {
    calls.add('start');
    if (restartFails) throw PlatformException(code: 'failed');
    state = state.copyWith(status: const RuntimeStatus(phase: RuntimePhase.running));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<List<String>> _show(
  WidgetTester tester, {
  bool canSend = true,
  bool restartFails = false,
  TransitionBuilder? builder,
  RuntimeStatus initial = const RuntimeStatus(phase: RuntimePhase.running),
  Map<String, Future<Object?> Function()> handlers = const {},
}) async {
  final calls = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_channel, (call) async {
    calls.add(call.method);
    final handler = handlers[call.method];
    if (handler != null) return handler();
    return switch (call.method) {
      'canSend' => canSend,
      'export' => 42,
      'publish' || 'save' || 'openMinnow' => true,
      'discard' => null,
      _ => fail('Unexpected method ${call.method}'),
    };
  });
  addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [localRuntimeProvider.overrideWith(() => _Runtime(calls, initial, restartFails))],
      child: MaterialApp(
        theme: buildLightTheme(),
        builder: builder,
        home: const Scaffold(body: SingleChildScrollView(child: MigrationGuideTile(primary: true))),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return calls;
}

void main() {
  for (final size in [const Size(320, 600), const Size(640, 320)]) {
    testWidgets('ZIP actions remain aligned and clear of system insets at $size', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const padding = EdgeInsets.only(top: 28, bottom: 24);
      final packing = Completer<int>();
      await _show(
        tester,
        canSend: false,
        handlers: {'export': () => packing.future},
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(padding: padding, viewPadding: padding, textScaler: const TextScaler.linear(1.8)),
          child: child!,
        ),
      );
      await _tap(tester, _zipOptions);
      final initial = tester.getRect(_zip);
      expect(initial.center.dx, closeTo(size.width / 2, 0.1));
      expect(initial.bottom, closeTo(size.height - padding.bottom - (size.height < 340 ? 24 : 74), 0.1));
      expect(initial.width, greaterThanOrEqualTo(256));
      await tester.ensureVisible(find.text(appL10n.dshExportDownload));
      await tester.pumpAndSettle();
      expect(find.text(appL10n.dshExportDownload).hitTestable(), findsOneWidget);
      expect(tester.getRect(_zip), initial);
      await tester.tap(_zip);
      await tester.pump();
      final cancel = find.widgetWithText(OutlinedButton, appL10n.commonCancel);
      expect(cancel.hitTestable(), findsOneWidget);
      expect(tester.getRect(cancel).bottomCenter, initial.bottomCenter);
      packing.complete(3);
      await tester.pumpAndSettle();
      final close = find.widgetWithText(FilledButton, appL10n.commonClose);
      expect(close.hitTestable(), findsOneWidget);
      expect(tester.getRect(close).bottomCenter, initial.bottomCenter);
      expect(tester.takeException(), isNull);
    });
  }

  for (final portrait in [true, false]) {
    testWidgets('both export actions stay reachable with large text, portrait=$portrait', (tester) async {
      await tester.binding.setSurfaceSize(portrait ? const Size(320, 640) : const Size(640, 320));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: portrait ? buildLightTheme() : buildDarkTheme(),
          home: const Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(1.6)),
              child: SingleChildScrollView(child: MigrationGuideTile(primary: true)),
            ),
          ),
        ),
      );
      for (final action in [_oneTap, _zipOptions]) {
        await tester.ensureVisible(action);
        await tester.pumpAndSettle();
        expect(action.hitTestable(), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('one tap pauses, snapshots, resumes and opens Minnow without confirmation', (tester) async {
    final calls = await _show(tester);
    expect(find.text(appL10n.dshExportScope), findsOneWidget);
    expect(find.text(appL10n.dshExportHint), findsOneWidget);
    expect(find.text(appL10n.dshExportSend), findsOneWidget);
    expect(calls, isEmpty);
    await _tap(tester, _oneTap);
    expect(calls, ['canSend', 'stop', 'export', 'start', 'publish', 'openMinnow']);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('if opening fails retry uses the published backup without a second snapshot', (tester) async {
    var opens = 0;
    final calls = await _show(tester, handlers: {'openMinnow': () async => ++opens == 2});
    await _tap(tester, _oneTap);
    expect(find.text(appL10n.dshExportOpenFailed), findsOneWidget);
    expect(find.text(appL10n.dshExportSent(42)), findsOneWidget);
    await _tap(tester, find.text(appL10n.dshExportOpen));
    expect(calls, ['canSend', 'stop', 'export', 'start', 'publish', 'openMinnow', 'openMinnow']);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('ZIP options never start a transfer, even with Minnow installed', (tester) async {
    final calls = await _show(tester);
    await _tap(tester, _zipOptions);
    expect(find.text(appL10n.dshExportPrivacy), findsOneWidget);
    expect(calls, ['canSend']);
    expect(_send, findsNothing);
    await _tap(tester, _zip);
    expect(calls, ['canSend', 'stop', 'export', 'start', 'save']);
    expect(find.text(appL10n.dshExportSaved(42)), findsOneWidget);
  });

  testWidgets('ZIP remains available without Minnow and the picker can be cancelled and retried', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var saves = 0;
    final calls = await _show(
      tester,
      canSend: false,
      handlers: {
        'save': () async {
          if (++saves == 1) throw PlatformException(code: 'cancelled');
          return true;
        },
      },
    );
    await _tap(tester, _oneTap);
    expect(calls, ['canSend']);
    expect(_send, findsNothing);
    expect(find.text(appL10n.dshExportDownload), findsOneWidget);
    await _tap(tester, _zip);
    expect(find.text(appL10n.dshExportFailed), findsNothing);
    await _tap(tester, _zip);
    expect(find.text(appL10n.dshExportSaved(42)), findsOneWidget);
    expect(calls, ['canSend', 'stop', 'export', 'start', 'save', 'stop', 'export', 'start', 'save']);
  });

  testWidgets('a late cancel discards only the unpublished ZIP and restores the engine', (tester) async {
    final packing = Completer<int>();
    final calls = await _show(
      tester,
      handlers: {'export': () => packing.future, 'cancel': () async => packing.complete(42)},
    );
    await tester.tap(_oneTap);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text(appL10n.dshExportPacking), findsOneWidget);
    await _tap(tester, find.text(appL10n.commonCancel));
    expect(calls, ['canSend', 'stop', 'export', 'cancel', 'start', 'discard']);
    expect(_send, findsOneWidget);
  });

  testWidgets('transfer errors restore the engine and allow switching to a ZIP', (tester) async {
    var attempts = 0;
    final calls = await _show(
      tester,
      handlers: {
        'export': () async {
          if (++attempts == 1) throw PlatformException(code: 'changed');
          return 42;
        },
      },
    );
    await _tap(tester, _oneTap);
    expect(find.text(appL10n.dshExportChanged), findsOneWidget);
    expect(find.text(appL10n.commonRetry), findsOneWidget);
    expect(calls, ['canSend', 'stop', 'export', 'start']);
    await _tap(tester, _zip);
    expect(calls.last, 'save');
    expect(find.text(appL10n.dshExportSaved(42)), findsOneWidget);
  });

  testWidgets('a changed receiver cannot consume the archive and still allows saving a fresh ZIP', (tester) async {
    final calls = await _show(tester, handlers: {'publish': () async => throw PlatformException(code: 'signature')});
    await _tap(tester, _oneTap);
    expect(find.text(appL10n.dshExportSignature), findsOneWidget);
    expect(_send, findsNothing);
    await _tap(tester, _zip);
    expect(calls, ['canSend', 'stop', 'export', 'start', 'publish', 'stop', 'export', 'start', 'save']);
  });

  testWidgets('active engine installation blocks the snapshot without stopping the installer', (tester) async {
    final calls = await _show(tester, initial: const RuntimeStatus(phase: RuntimePhase.installing));
    await _tap(tester, _oneTap);
    expect(find.text(appL10n.dshExportBusy), findsOneWidget);
    expect(calls, ['canSend']);
  });

  for (final maintenance in [true, false]) {
    testWidgets('an intentional stop stays stopped with maintenance=$maintenance', (tester) async {
      final calls = await _show(
        tester,
        initial: RuntimeStatus(phase: RuntimePhase.installed, rootMaintenanceEnabled: maintenance),
      );
      await _tap(tester, _zipOptions);
      await _tap(tester, _zip);
      expect(calls, ['canSend', 'export', 'save']);
    });
  }

  testWidgets('engine restart failure is reported alongside a usable export', (tester) async {
    final calls = await _show(tester, restartFails: true);
    await _tap(tester, _oneTap);
    expect(calls.last, 'openMinnow');
    expect(find.text(appL10n.dshExportRestartFailed), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
