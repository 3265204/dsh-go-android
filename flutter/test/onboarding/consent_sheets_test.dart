import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/phone/phone_state.dart';
import 'package:dsh_app/state/plugins/ask_ai.dart';
import 'package:dsh_app/ui/access/phone_mode_sheet.dart';
import 'package:dsh_app/ui/common/ask_ai.dart';
import 'package:dsh_app/ui/common/risk_notice.dart';
import 'package:dsh_app/ui/phone/phone_disclosure_sheet.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<BuildContext> _render(WidgetTester tester, {Size size = const Size(360, 780), double scale = 1}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [askAiAvailableProvider.overrideWithValue(true)],
      child: MaterialApp(
        theme: buildDarkTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const Scaffold(),
      ),
    ),
  );
  return tester.element(find.byType(Scaffold));
}

void main() {
  final confirmMode = find.byKey(const ValueKey('phone-mode-confirm'));

  testWidgets('setup waits for both sheets to leave before advancing', (tester) async {
    final context = await _render(tester);
    PhoneConfirmMode? chosen;
    Future<void> run() async {
      if (await showPhoneDisclosure(context, onboarding: true) && context.mounted) {
        chosen = await showPhoneModeSheet(context);
      }
    }

    final result = run();
    await tester.pumpAndSettle();
    expect(find.byType(AskAiLink), findsNothing);
    expect(find.text(appL10n.phoneDisclosureRestartNote), findsNothing);
    expect(find.text(appL10n.phoneDisclosureWhoBody), findsOneWidget);
    expect(find.text(appL10n.phoneDisclosureNeverBody), findsOneWidget);
    expect(tester.state<ScrollableState>(find.byType(Scrollable)).position.maxScrollExtent, 0);
    await tester.tap(find.text(appL10n.phoneDisclosureAgreeContinue));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(PhoneDisclosureSheet), findsOneWidget);
    expect(find.byType(PhoneModeSheet), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(PhoneDisclosureSheet), findsNothing);
    expect(tester.widget<FilledButton>(confirmMode).onPressed, isNull);
    await tester.tap(find.text(appL10n.phoneConfirmAsk));
    await tester.pumpAndSettle();
    await tester.tap(confirmMode);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(PhoneModeSheet), findsOneWidget);
    expect(chosen, isNull);
    await tester.pumpAndSettle();
    await result;
    expect(chosen, PhoneConfirmMode.ask);
  });

  testWidgets('large text on a small display keeps both Back actions reachable without consenting', (tester) async {
    final context = await _render(tester, size: const Size(320, 568), scale: 1.6);
    final disclosure = showPhoneDisclosure(context, onboarding: true);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(appL10n.phoneDisclosureStopBody));
    await tester.tap(find.text(appL10n.commonBack));
    await tester.pumpAndSettle();
    expect(await disclosure, isFalse);
    expect(context.mounted, isTrue);
    final mode = showPhoneModeSheet(context);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(appL10n.phoneConfirmAlways));
    await tester.tap(find.text(appL10n.phoneConfirmAlways));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(appL10n.phoneModeAutoNote));
    await tester.tap(find.byKey(const ValueKey('phone-mode-back')));
    await tester.pumpAndSettle();
    expect(await mode, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('setup file notice hides chat and waits for dismissal; settings retain help', (tester) async {
    final context = await _render(tester);
    bool? granted;
    final result = confirmRisk(context, RiskNotices.phoneFilesFirstRun, onboarding: true).then((ok) => granted = ok);
    await tester.pumpAndSettle();
    expect(find.byType(AskAiLink), findsNothing);
    await tester.tap(find.byKey(const ValueKey('risk-confirm')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(granted, isNull);
    await tester.pumpAndSettle();
    await result;
    expect(granted, isTrue);
    expect(context.mounted, isTrue);
    final settings = showPhoneDisclosure(context);
    await tester.pumpAndSettle();
    expect(find.byType(AskAiLink), findsOneWidget);
    expect(find.text(appL10n.phoneDisclosureRestartNote), findsOneWidget);
    await tester.tap(find.text(appL10n.phoneDisclosureNotNow));
    await tester.pumpAndSettle();
    expect(await settings, isFalse);
  });
}
