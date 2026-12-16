import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/ui/onboarding/runtime_setup_page.dart';
import 'package:dsh_app/ui/onboarding/setup_progress.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _InstallRecorder extends RuntimeInstallController {
  final requests = <bool>[];

  @override
  Future<void> install({bool dropKept = false}) async => requests.add(dropKept);
}

void main() {
  testWidgets('failed restore must explicitly confirm before discarding its retained files', (tester) async {
    final recorder = _InstallRecorder();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRuntimeProvider.overrideWithBuild(
            (_, _) => const LocalRuntimeState(
              status: RuntimeStatus(phase: RuntimePhase.error, error: 'install failed: keep: unavailable'),
            ),
          ),
          runtimeInstallProvider.overrideWith(() => recorder),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: RuntimeSetupPage(onDone: () {}),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    final trigger = find.widgetWithText(TextButton, appL10n.shellRuntimeContinueWithoutKept);
    await tester.ensureVisible(trigger);
    await tester.tap(trigger);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text(appL10n.setupDiscardKeptBody), findsOneWidget);
    expect(recorder.requests, isEmpty);

    await tester.tap(find.text(appL10n.commonCancel));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(recorder.requests, isEmpty);

    await tester.tap(trigger);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.tap(find.widgetWithText(FilledButton, appL10n.shellRuntimeContinueWithoutKept));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(recorder.requests, [true]);
  });
}
