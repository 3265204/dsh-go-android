import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/misc/talk_days_state.dart';
import 'package:dsh_app/state/misc/visit_days_state.dart';
import 'package:dsh_app/ui/shell/visit_calendar.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'the calendar distinguishes today and previous visits, dark=$dark',
      (tester) async {
        final theme = dark ? buildDarkTheme() : buildLightTheme();
        final colors = theme.colorScheme;
        await tester.binding.setSurfaceSize(const Size(336, 760));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              visitClockProvider.overrideWithValue(
                () => DateTime(2026, 12, 30),
              ),
              visitDaysProvider.overrideWithBuild(
                (ref, notifier) => const VisitDays(
                  days: {20261227, 20261228, 20261230},
                  lit: 20261230,
                  loaded: true,
                ),
              ),
              talkDaysProvider.overrideWithBuild(
                (ref, notifier) => const TalkDays(loaded: true),
              ),
            ],
            child: MaterialApp(
              theme: theme,
              localizationsDelegates: L10n.localizationsDelegates,
              supportedLocales: L10n.supportedLocales,
              home: const Scaffold(body: VisitCalendar()),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  disableAnimations: true,
                  textScaler: TextScaler.linear(1.5),
                ),
                child: child!,
              ),
            ),
          ),
        );
        await tester.pump();
        Finder date(int day) => find
            .descendant(
              of: find.byType(VisitCalendar),
              matching: find.text('$day'),
            )
            .first;
        Color? ink(int day) => tester.widget<Text>(date(day)).style?.color;
        expect(ink(30), colors.onPrimary);
        expect(ink(28), colors.onPrimaryContainer);
        expect(ink(29), colors.onSurfaceVariant);
        await tester.tap(date(30));
        await tester.pump();
        expect(ink(30), colors.onPrimary);
      },
    );
  }
}
