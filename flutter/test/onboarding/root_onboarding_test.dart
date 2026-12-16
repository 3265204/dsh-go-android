import 'dart:async';

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/runtime/local_footprint.dart';
import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/account/account_state.dart';
import 'package:dsh_app/state/core/android_features.dart';
import 'package:dsh_app/state/core/onboarding_state.dart';
import 'package:dsh_app/state/phone/access_state.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:dsh_app/ui/onboarding/access_step.dart';
import 'package:dsh_app/ui/onboarding/api_key_page.dart';
import 'package:dsh_app/ui/onboarding/appearance_step.dart';
import 'package:dsh_app/ui/onboarding/connect_page.dart';
import 'package:dsh_app/ui/onboarding/local_install.dart';
import 'package:dsh_app/ui/onboarding/official_channels_page.dart';
import 'package:dsh_app/ui/onboarding/runtime_setup_page.dart';
import 'package:dsh_app/ui/onboarding/welcome_page.dart';
import 'package:dsh_app/ui/shell/root_gate.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_app/ui_config/ui_skill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Runtime extends LocalRuntimeController {
  int installs = 0;
  int starts = 0;

  @override
  LocalRuntimeState build() => const LocalRuntimeState(
    loaded: true,
    status: RuntimeStatus(phase: RuntimePhase.notInstalled, bundledVersion: '1'),
  );

  @override
  Future<void> install() async {
    installs++;
    state = state.copyWith(status: const RuntimeStatus(phase: RuntimePhase.installing));
  }

  void finish() {
    state = state.copyWith(
      status: const RuntimeStatus(phase: RuntimePhase.installed, installedVersion: '1', bundledVersion: '1'),
    );
  }

  void fail() {
    state = state.copyWith(status: const RuntimeStatus(phase: RuntimePhase.error));
  }

  @override
  Future<void> start() async => starts++;
}

class _Prefs extends OnboardingPrefsController {
  final saved = Completer<void>();
  int writes = 0;

  @override
  Future<void> setSetupStep(SetupStep? step) async {
    writes++;
    await saved.future;
    await super.setSetupStep(step);
  }
}

void main() {
  final back = find.byKey(const ValueKey('onboarding-back'));
  final install = find.byKey(const ValueKey('install-local-runtime'));
  final notice = find.byKey(const ValueKey('official-channels-continue'));
  final skip = find.byKey(const ValueKey('access-secondary-0'));
  late _Runtime runtime;
  late _Prefs prefs;

  Future<void> render(WidgetTester tester, {String? resume}) async {
    runtime = _Runtime();
    prefs = _Prefs();
    SharedPreferences.setMockInitialValues({
      if (resume != null) ...{
        'onboarding_welcome_seen': true,
        'onboarding_official_channels_seen': true,
        'onboarding_setup_step': resume,
      },
    });
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRuntimeProvider.overrideWith(() => runtime),
          onboardingPrefsProvider.overrideWith(() => prefs),
          settingsProvider.overrideWithBuild((_, _) => const AppSettings(loaded: true)),
          operatingSystemProvider.overrideWithValue('android'),
          uiSkillAutoInstallProvider.overrideWithBuild((_, _) => null),
          accountEngineStarterProvider.overrideWithValue(() async {}),
          accountProvider.overrideWithBuild((_, _) => const AccountState()),
          localFootprintProvider.overrideWith((_) async => const LocalFootprint(unpackedMb: 1100)),
          accessReadingsProvider.overrideWithBuild((_, _) async => const AccessReadings(calendar: true)),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const RootGate(home: Text('Home')),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> finish(WidgetTester tester) async {
    runtime.finish();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
  }

  testWidgets('first run waits for checkpoint and install, back never reinstalls or skips a step', (tester) async {
    await render(tester);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(back, findsNothing);
    await tester.tap(find.text(appL10n.shellGetStarted));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(find.byType(WelcomePage, skipOffstage: false), findsNothing);
    expect(find.byType(OfficialChannelsPage), findsOneWidget);
    await tester.pumpAndSettle();
    await tap(tester, back);
    expect(find.byType(WelcomePage), findsOneWidget);
    await tap(tester, find.text(appL10n.shellGetStarted));
    await tap(tester, notice);
    await tap(tester, back);
    expect(find.byType(OfficialChannelsPage), findsOneWidget);
    await tap(tester, notice);
    await tester.tap(install);
    await tester.tap(install);
    await tester.pump();
    expect(prefs.writes, 1);
    expect(runtime.installs, 0);
    prefs.saved.complete();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(runtime.installs, 1);
    expect(find.byType(RuntimeSetupPage), findsOneWidget);
    expect(find.byType(AppearanceStepPage), findsNothing);
    await finish(tester);
    expect(find.byType(AppearanceStepPage), findsOneWidget);
    await tap(tester, back);
    expect(find.byType(LocalInstallConfirmation), findsOneWidget);
    expect(find.text(appL10n.setupLocalInstall), findsNothing);
    await tap(tester, install);
    expect(find.byType(AppearanceStepPage), findsOneWidget);
    await tap(tester, find.text(appL10n.commonContinue));
    expect(find.byType(AccessStepPage), findsOneWidget);
    await tap(tester, skip);
    await tap(tester, find.text(appL10n.shellUseApiKey));
    expect(find.byType(ApiKeyPage), findsOneWidget);
    await tap(tester, back);
    expect(find.byType(ApiKeyPage), findsNothing);
    expect(find.byType(ConnectPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('review-intro')), findsOneWidget);
    await tap(tester, back);
    expect(find.byType(AppearanceStepPage), findsOneWidget);
    expect(runtime.installs, 1);
    expect(runtime.starts, 1);
    final storage = await SharedPreferences.getInstance();
    expect(storage.getString('onboarding_setup_step'), 'appearance');
    await tap(tester, find.text(appL10n.commonContinue));
    await tap(tester, skip);
    await tap(tester, find.text(appL10n.shellSetUpLater));
    expect(find.text('Home'), findsOneWidget);
    expect(storage.getString('onboarding_setup_step'), isNull);
  });

  testWidgets('runtime failure cancels a pending advance, retries resume the saved access step', (tester) async {
    await render(tester, resume: 'access');
    prefs.saved.complete();
    runtime.finish();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    runtime.fail();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(RuntimeSetupPage), findsOneWidget);
    expect(find.byType(AccessStepPage), findsNothing);
    await tester.tap(find.text(appL10n.commonRetry));
    await tester.pump();
    await finish(tester);
    expect(find.byType(AccessStepPage), findsOneWidget);
    expect(runtime.installs, 2);
  });

  testWidgets('a completed legacy setup only waits for the install, without replaying the wizard', (tester) async {
    await render(tester, resume: 'finishing');
    prefs.saved.complete();
    await prefs.setKeySkipped(true);
    await finish(tester);
    expect(find.text('Home'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('onboarding_setup_step'), isNull);
    expect(runtime.installs, 1);
  });

  testWidgets('an interrupted install resumes the saved step; key setup goes back to the summary', (tester) async {
    await render(tester, resume: 'connect');
    prefs.saved.complete();
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(RuntimeSetupPage), findsOneWidget);
    expect(find.byType(ConnectPage), findsNothing);
    await finish(tester);
    expect(find.byType(ConnectPage), findsOneWidget);
    await tap(tester, back);
    expect(find.byKey(const ValueKey('access-summary-card')), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('onboarding_setup_step'), 'access');
    await tap(tester, back);
    expect(find.byKey(const ValueKey('access-step-calendar')), findsOneWidget);
    expect(runtime.installs, 1);
  });
}
