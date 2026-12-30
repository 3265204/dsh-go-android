import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/ui/engine/root_maintenance_banner.dart';
import 'package:dsh_app/ui/safe_mode/safe_mode_banner.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const states = {
    'probation': RuntimeStatus(phase: RuntimePhase.running, safeState: SafeModeState.probation),
    'safe': RuntimeStatus(phase: RuntimePhase.running, mode: EngineMode.safe),
    'maintenance': RuntimeStatus(phase: RuntimePhase.installed, rootMaintenanceEnabled: true),
  };
  for (final language in ['en', 'zh']) {
    for (final mode in states.keys) {
      testWidgets('$language announces $mode with localized punctuation', (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [localRuntimeProvider.overrideWithBuild((ref, _) => LocalRuntimeState(status: states[mode]!))],
            child: MaterialApp(
              theme: buildLightTheme(),
              locale: Locale(language),
              supportedLocales: AppLocale.supported,
              localizationsDelegates: L10n.localizationsDelegates,
              home: const Scaffold(body: Column(children: [SafeModeBanner(), RootMaintenanceBanner()])),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final l10n = tester.element(find.byType(Scaffold)).l10n;
        final (title, body) = switch (mode) {
          'safe' => (l10n.phoneSafeBannerTitle, l10n.phoneSafeBannerRunningHint),
          'probation' => (l10n.phoneSafeBannerProbation, l10n.phoneSafeBannerProbationHint),
          _ => (l10n.fileSharingBannerTitle, l10n.fileSharingBannerBody),
        };
        final separator = language == 'zh' ? '。' : '. ';
        expect(find.bySemanticsLabel(RegExp(RegExp.escape('$title$separator$body'))), findsOneWidget);
      });
    }
  }
}
