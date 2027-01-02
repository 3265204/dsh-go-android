import 'dart:async';

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/ui/onboarding/legacy_import.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const channel = MethodChannel('dsh/legacy-import');
final start = find.byKey(const ValueKey('import-legacy-home'));
final choose = find.byKey(const ValueKey('choose-legacy-home'));
final install = find.byKey(const ValueKey('install-local-runtime'));

Future<void> showImport(
  WidgetTester tester,
  Future<Object?> Function(MethodCall) handle, {
  VoidCallback? onInstall,
}) async {
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, handle);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  await tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      home: Scaffold(
        body: LegacyImport(installLabel: 'install', onInstall: onInstall ?? () => fail('unexpected install')),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a fresh install waits for the old package check, then continues directly', (tester) async {
    final status = Completer<String>();
    var installed = false;
    await showImport(tester, (_) => status.future, onInstall: () => installed = true);
    expect(tester.widget<FilledButton>(install).onPressed, isNull);
    status.complete('missing');
    await tester.pumpAndSettle();
    expect(start, findsNothing);
    await tap(tester, install);
    expect(installed, isTrue);
  });

  testWidgets('skipping an available import needs an explicit confirmation', (tester) async {
    var installed = false;
    await showImport(tester, (_) async => 'ready', onInstall: () => installed = true);
    await tap(tester, install);
    expect(find.text(appL10n.moveSkipHint), findsOneWidget);
    await tap(tester, find.text(appL10n.commonBack));
    expect(installed, isFalse);
    await tap(tester, install);
    await tap(tester, find.text(appL10n.commonContinue));
    expect(installed, isTrue);
  });

  for (final status in ['signature', 'upgrade']) {
    testWidgets('$status requires fixing the original install before opening the picker', (tester) async {
      await showImport(tester, (call) async {
        expect(call.method, 'status');
        return status;
      });
      await tap(tester, start);
      expect(find.text(status == 'signature' ? appL10n.moveSignature : appL10n.moveUpgrade), findsOneWidget);
      expect(choose, findsNothing);
      await tap(tester, find.text(appL10n.commonClose));
      expect(start, findsOneWidget);
    });
  }

  testWidgets('picker cancellation and wrong folder allow retry, success removes the import button', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var tries = 0;
    var installed = false;
    await showImport(tester, (call) async {
      if (call.method == 'status') return 'ready';
      expect(call.method, 'pick');
      if (++tries == 1) throw PlatformException(code: 'cancelled');
      if (tries == 2) throw PlatformException(code: 'folder');
      return 42;
    }, onInstall: () => installed = true);
    await tap(tester, start);
    await tap(tester, choose);
    expect(find.text(appL10n.moveFromDshHint), findsOneWidget);
    await tap(tester, choose);
    expect(find.text(appL10n.moveFolder), findsOneWidget);
    await tap(tester, choose);
    expect(find.text(appL10n.moveDone(42)), findsOneWidget);
    expect(choose, findsNothing);
    await tap(tester, find.text(appL10n.commonClose));
    expect(start, findsNothing);
    expect(installed, isFalse);
    await tap(tester, install);
    expect(installed, isTrue);
  });

  testWidgets('cancel during copy waits for native cleanup and keeps setup available', (tester) async {
    final copy = Completer<int>();
    await showImport(tester, (call) async {
      if (call.method == 'status') return 'ready';
      if (call.method == 'pick') return copy.future;
      expect(call.method, 'cancel');
      copy.completeError(PlatformException(code: 'cancelled'));
      return null;
    });
    await tap(tester, start);
    await tester.tap(choose);
    await tester.pump();
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(const MethodCall('copying')),
      (_) {},
    );
    await tester.pump();
    expect(find.text(appL10n.moveCopying), findsOneWidget);
    await tap(tester, find.text(appL10n.commonCancel));
    expect(copy.isCompleted, isTrue);
    expect(choose, findsOneWidget);
  });

  testWidgets('an existing home blocks replacement', (tester) async {
    await showImport(tester, (call) async {
      if (call.method == 'status') return 'ready';
      throw PlatformException(code: 'occupied');
    });
    await tap(tester, start);
    await tap(tester, choose);
    expect(find.text(appL10n.moveOccupied), findsOneWidget);
    expect(choose, findsNothing);
  });
}
