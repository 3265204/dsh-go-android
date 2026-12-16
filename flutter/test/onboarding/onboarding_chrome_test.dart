import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/ui/onboarding/onboarding_scaffold.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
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
                child: OnboardingSwitcher(
                  child: KeyedSubtree(
                    key: ValueKey(current),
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
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    step.value = 2;
    await tester.pump(const Duration(milliseconds: 160));
    expect(tester.takeException(), isNull);
    expect(find.byType(OnboardingStepBar), findsOneWidget);
    expect(find.text('Page 1', skipOffstage: false), findsNothing);
    expect(find.text('Page 2'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(OnboardingStepBar), findsOneWidget);
    expect(find.text('Page 2'), findsOneWidget);
    expect(find.text('Page 1'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
