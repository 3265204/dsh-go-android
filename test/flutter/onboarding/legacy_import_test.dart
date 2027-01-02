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
  bool handoff = false,
  TransitionBuilder? builder,
}) async {
  if (handoff) tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, handle);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  final page = Scaffold(
    body: LegacyImport(installLabel: 'install', onInstall: onInstall ?? () => fail('unexpected install')),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      builder: builder,
      home: handoff ? LegacyHandoff(child: page) : page,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> openFolder(WidgetTester tester) async {
  final folder = find.byKey(const ValueKey('import-legacy-folder'));
  await tester.ensureVisible(folder);
  await tap(tester, folder);
}

void main() {
  final receive = find.byKey(const ValueKey('receive-legacy-backup'));
  final zip = find.byKey(const ValueKey('choose-legacy-zip'));

  for (final size in [const Size(320, 600), const Size(640, 320)]) {
    testWidgets('receive, progress and completion share the same safe button line at $size', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final copy = Completer<int>();
      final compact = size.width > size.height;
      final padding = EdgeInsets.fromLTRB(compact ? 36 : 0, 28, 0, 24);
      await showImport(
        tester,
        (call) async {
          if (call.method == 'status') return 'prepared';
          expect(call.method, 'receive');
          return copy.future;
        },
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(padding: padding, viewPadding: padding, textScaler: const TextScaler.linear(1.8)),
          child: child!,
        ),
      );
      await tap(tester, start);
      final initial = tester.getRect(receive);
      expect(initial.center.dx, closeTo((size.width + padding.left) / 2, 0.1));
      expect(initial.bottom, closeTo(size.height - padding.bottom - (compact ? 24 : 74), 0.1));
      expect(initial.width, greaterThanOrEqualTo(256));
      await tester.ensureVisible(zip);
      await tester.pumpAndSettle();
      expect(zip.hitTestable(), findsOneWidget);
      expect(tester.getRect(receive), initial);
      await tester.tap(receive);
      await tester.pump();
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        channel.name,
        const StandardMethodCodec().encodeMethodCall(const MethodCall('copying')),
        (_) {},
      );
      await tester.pump();
      final cancel = find.widgetWithText(OutlinedButton, appL10n.commonCancel);
      expect(cancel.hitTestable(), findsOneWidget);
      expect(tester.getRect(cancel).bottomCenter, initial.bottomCenter);
      copy.complete(3);
      await tester.pumpAndSettle();
      final close = find.widgetWithText(FilledButton, appL10n.commonClose);
      expect(close.hitTestable(), findsOneWidget);
      expect(tester.getRect(close).bottomCenter, initial.bottomCenter);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('one tap in DSH starts one import without a picker or a skip prompt', (tester) async {
    var imports = 0;
    var installed = false;
    await showImport(
      tester,
      (call) async {
        switch (call.method) {
          case 'status':
            return imports == 0 ? 'prepared' : 'done';
          case 'takeHandoff':
            return imports == 0;
          case 'receive':
            imports++;
            return 29;
          default:
            fail('Unexpected method ${call.method}');
        }
      },
      handoff: true,
      onInstall: () => installed = true,
    );
    expect(find.text(appL10n.moveArchiveDone(29)), findsOneWidget);
    expect(receive, findsNothing);
    expect(zip, findsNothing);
    expect(installed, isFalse);
    await tap(tester, find.text(appL10n.commonClose));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(imports, 1);
    expect(start, findsNothing);
    await tap(tester, install);
    expect(installed, isTrue);
  });

  testWidgets('warm handoff reuses an open dialog and protects an existing home', (tester) async {
    var pending = false;
    var imports = 0;
    await showImport(tester, (call) async {
      switch (call.method) {
        case 'status':
          return pending ? 'prepared' : 'ready';
        case 'takeHandoff':
          return pending;
        case 'receive':
          imports++;
          throw PlatformException(code: 'occupied');
        default:
          fail('Unexpected method ${call.method}');
      }
    }, handoff: true);
    expect(imports, 0);
    await tap(tester, start);
    pending = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(imports, 1);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(appL10n.moveOccupied), findsOneWidget);
    expect(receive, findsNothing);
  });

  testWidgets('ordinary launch leaves a prepared backup untouched', (tester) async {
    await showImport(tester, (call) async {
      if (call.method == 'takeHandoff') return false;
      expect(call.method, 'status');
      return 'prepared';
    }, handoff: true);
    expect(find.byType(AlertDialog), findsNothing);
    expect(start, findsOneWidget);
  });

  testWidgets('a same-device export can be received before installing without a picker', (tester) async {
    await showImport(tester, (call) async {
      if (call.method == 'status') return 'prepared';
      expect(call.method, 'receive');
      return 37;
    });
    await tap(tester, start);
    expect(find.text(appL10n.moveReady), findsOneWidget);
    expect(choose, findsNothing);
    await tap(tester, receive);
    expect(find.text(appL10n.moveArchiveDone(37)), findsOneWidget);
    await tap(tester, find.text(appL10n.commonClose));
    expect(start, findsNothing);
  });

  testWidgets('a backup created while the import dialog is open appears on resume', (tester) async {
    var status = 'ready';
    await showImport(tester, (call) async => status);
    await tap(tester, start);
    expect(receive, findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    status = 'prepared';
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(receive, findsOneWidget);
  });

  testWidgets('a ZIP works without the old app and a damaged archive can be retried', (tester) async {
    var attempts = 0;
    await showImport(tester, (call) async {
      if (call.method == 'status') return 'file';
      expect(call.method, 'importZip');
      if (++attempts == 1) throw PlatformException(code: 'invalid');
      return 19;
    });
    await tap(tester, start);
    expect(receive, findsNothing);
    await tap(tester, zip);
    expect(find.text(appL10n.moveInvalidZip), findsOneWidget);
    await tap(tester, zip);
    expect(find.text(appL10n.moveArchiveDone(19)), findsOneWidget);
  });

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
    await openFolder(tester);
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
    await openFolder(tester);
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
    await openFolder(tester);
    await tap(tester, choose);
    expect(find.text(appL10n.moveOccupied), findsOneWidget);
    expect(choose, findsNothing);
  });
}
