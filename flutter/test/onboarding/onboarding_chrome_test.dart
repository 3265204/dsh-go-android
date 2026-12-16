import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/ui/common/step_transition.dart';
import 'package:dsh_app/ui/onboarding/onboarding_scaffold.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a reading page scrolls to its action without intrinsic height layout', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: OnboardingScaffold(
          fillHeight: false,
          children: [
            const Text('Guide'),
            const SizedBox(height: 900),
            FilledButton(onPressed: () => tapped = true, child: const Text('Done')),
          ],
        ),
      ),
    );
    expect(find.byType(IntrinsicHeight), findsNothing);
    await tester.ensureVisible(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    expect(tapped, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('only the current onboarding body is mounted, including during animation', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final step = ValueNotifier(1);
    addTearDown(step.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildLightTheme(),
          home: ValueListenableBuilder<int>(
            valueListenable: step,
            builder: (context, current, _) => OnboardingProgress(
              step: current,
              steps: 5,
              since: DateTime.now(),
              child: OnboardingChrome(
                child: AppStepTransition(
                  step: current,
                  child: OnboardingScaffold(
                    children: [
                      const Spacer(),
                      Text('Page $current'),
                      const Spacer(flex: 2),
                      FilledButton(onPressed: () {}, child: Text(appL10n.commonContinue)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    final settled = tester.getTopLeft(find.byType(OnboardingScaffold)).dx;
    step.value = 2;
    await tester.pump();
    final start = tester.getTopLeft(find.byType(OnboardingScaffold)).dx;
    await tester.pump(const Duration(milliseconds: 120));
    final mid = tester.getTopLeft(find.byType(OnboardingScaffold)).dx;
    expect(mid, greaterThan(settled));
    expect(mid, lessThan(start));
    expect(tester.takeException(), isNull);
    expect(find.byType(OnboardingStepBar), findsOneWidget);
    expect(find.text('Page 1', skipOffstage: false), findsNothing);
    expect(find.text('Page 2'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.getTopLeft(find.byType(OnboardingScaffold)).dx, settled);
    expect(find.byType(OnboardingStepBar), findsOneWidget);
    expect(find.text('Page 2'), findsOneWidget);
    expect(find.text('Page 1'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
