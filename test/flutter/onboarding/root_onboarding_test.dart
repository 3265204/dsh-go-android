import 'dart:async';

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/runtime/local_footprint.dart';
import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/account/account_state.dart';
import 'package:dsh_app/state/core/onboarding_state.dart';
import 'package:dsh_app/state/phone/access_state.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:dsh_app/ui/onboarding/access_step.dart';
import 'package:dsh_app/ui/onboarding/api_key_page.dart';
import 'package:dsh_app/ui/onboarding/ai_personalization_step.dart';
import 'package:dsh_app/ui/onboarding/appearance_step.dart';
import 'package:dsh_app/ui/onboarding/connect_page.dart';
import 'package:dsh_app/ui/onboarding/local_install.dart';
import 'package:dsh_app/ui/onboarding/official_channels_page.dart';
import 'package:dsh_app/ui/onboarding/onboarding_scaffold.dart';
import 'package:dsh_app/ui/onboarding/runtime_setup_page.dart';
import 'package:dsh_app/ui/onboarding/welcome_page.dart';
import 'package:dsh_app/ui/shell/root_gate.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_app/ui_config/ui_skill.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Account extends AccountController {
  int logins = 0;

  @override
  AccountState build() => const AccountState();

  @override
  Future<SignInResult> signIn({Brightness? brightness}) async {
    logins++;
    return SignInResult.cancelled;
  }
}

class _Runtime extends LocalRuntimeController {
  _Runtime(this.initial, this.rejectInstall);
  final RuntimeStatus initial;
  bool rejectInstall;
  int installs = 0;
  int starts = 0;

  @override
  LocalRuntimeState build() => LocalRuntimeState(loaded: true, status: initial);

  @override
  Future<void> install() async {
    installs++;
    if (rejectInstall) throw StateError('bridge failed before the first install event');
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
  late _Account account;

  Future<void> render(
    WidgetTester tester, {
    String? resume,
    RuntimeStatus initial = const RuntimeStatus(phase: RuntimePhase.notInstalled, bundledVersion: '1'),
    bool rejectInstall = false,
    bool configured = false,
    String migration = 'missing',
  }) async {
    const legacy = MethodChannel('dsh/legacy-import');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(legacy, (call) async => call.method == 'receive' ? 8 : migration);
    addTearDown(() => messenger.setMockMethodCallHandler(legacy, null));
    runtime = _Runtime(initial, rejectInstall);
    account = _Account();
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
          settingsProvider.overrideWithBuild(
            (_, _) => AppSettings(loaded: true, apiKey: configured ? 'configured' : ''),
          ),
          uiSkillAutoInstallProvider.overrideWithBuild((_, _) => null),
          accountEngineStarterProvider.overrideWithValue(() async {}),
          accountProvider.overrideWith(() => account),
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

  Future<void> chooseWhileInstalling(WidgetTester tester, String label) async {
    final action = find.text(label);
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(RuntimeSetupPage), findsOneWidget);
    expect(tester.widget<OnboardingStepBar>(find.byType(OnboardingStepBar)).step, 5);
    expect(account.logins, 0);
  }

  for (final size in [const Size(390, 844), const Size(844, 390)]) {
    testWidgets('first-run primary actions share a safe position across steps and import at $size', (tester) async {
      await render(tester, migration: 'prepared');
      tester.view.physicalSize = size;
      final landscape = size.width > size.height;
      tester.view.padding = FakeViewPadding(left: landscape ? 36 : 0, top: 24, bottom: 20);
      tester.view.viewPadding = tester.view.padding;
      await tester.pumpAndSettle();
      final start = find.widgetWithText(FilledButton, appL10n.shellGetStarted);
      final anchor = tester.getRect(start);
      expect(anchor.bottom, size.height - 20 - 74);
      expect(anchor.center.dx, (size.width + tester.view.padding.left) / 2);
      Future<void> advance(Finder button) async {
        expect(button.hitTestable(), findsOneWidget);
        expect(tester.getRect(button).center, anchor.center);
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      await advance(start);
      await advance(notice);
      await advance(find.byKey(const ValueKey('import-legacy-home')));
      await advance(find.byKey(const ValueKey('receive-legacy-backup')));
      await advance(find.widgetWithText(FilledButton, appL10n.commonClose));
      prefs.saved.complete();
      await advance(install);
      await advance(find.widgetWithText(FilledButton, appL10n.commonContinue));
      await advance(find.widgetWithText(FilledButton, appL10n.commonContinue));
      expect(tester.getRect(find.byKey(const ValueKey('access-primary'))), anchor);
      await finish(tester);
      await tap(tester, skip);
      expect(tester.getRect(find.widgetWithText(FilledButton, appL10n.shellSignInDeepSeek)), anchor);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('first run saves consent before unpacking alongside appearance and access; Back never reinstalls', (
    tester,
  ) async {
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
    expect(find.byType(RuntimeSetupPage), findsNothing);
    expect(find.byType(AppearanceStepPage), findsOneWidget);
    expect(runtime.starts, 0);
    await tap(tester, back);
    expect(find.byType(LocalInstallConfirmation), findsOneWidget);
    expect(find.text(appL10n.setupLocalInstall), findsNothing);
    await tap(tester, install);
    expect(find.byType(AppearanceStepPage), findsOneWidget);
    await tap(tester, find.text(appL10n.commonContinue));
    expect(find.byType(AiPersonalizationStep), findsOneWidget);
    final homeAi = find.byKey(const ValueKey('home-ai-suggestions'));
    final contextOptimization = find.byKey(const ValueKey('context-optimization'));
    final crossChatMemory = find.byKey(const ValueKey('cross-chat-memory'));
    final sensitiveCloud = find.byKey(const ValueKey('sensitive-memory-cloud'));

    expect(tester.getTopLeft(homeAi).dy, lessThan(tester.getTopLeft(contextOptimization).dy));
    bool enabled(Finder row) => tester.widget<Switch>(find.descendant(of: row, matching: find.byType(Switch))).value;
    expect(enabled(homeAi), false);
    expect(enabled(contextOptimization), false);
    expect(enabled(crossChatMemory), false);
    expect(sensitiveCloud, findsNothing);
    await tap(tester, crossChatMemory);
    expect(enabled(crossChatMemory), true);
    expect(enabled(sensitiveCloud), false);
    expect(enabled(contextOptimization), false);
    await tap(tester, homeAi);
    expect(enabled(homeAi), true);
    expect(enabled(contextOptimization), false);
    await tap(tester, find.text(appL10n.commonContinue));
    expect(find.byType(AccessStepPage), findsOneWidget);
    expect(runtime.starts, 0);
    await finish(tester);
    expect(runtime.starts, 0);
    expect(find.byType(AccessStepPage), findsOneWidget);
    await tap(tester, skip);
    expect(runtime.starts, 1);
    expect(find.byType(RuntimeSetupPage), findsNothing);
    await tap(tester, find.text(appL10n.shellUseApiKey));
    expect(find.byType(ApiKeyPage), findsOneWidget);
    await tap(tester, back);
    expect(find.byType(ApiKeyPage), findsNothing);
    expect(find.byType(ConnectPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('review-intro')), findsOneWidget);
    await tap(tester, back);
    expect(find.byType(AiPersonalizationStep), findsOneWidget);
    expect(enabled(homeAi), true);
    expect(enabled(contextOptimization), false);
    await tap(tester, back);
    expect(find.byType(AppearanceStepPage), findsOneWidget);
    expect(runtime.installs, 1);
    expect(runtime.starts, 1);
    final storage = await SharedPreferences.getInstance();
    expect(storage.getString('onboarding_setup_step'), 'appearance');
    await tap(tester, find.text(appL10n.commonContinue));
    await tap(tester, find.text(appL10n.commonContinue));
    await tap(tester, skip);
    await tap(tester, find.text(appL10n.shellSetUpLater));
    expect(find.text('Home'), findsOneWidget);
    expect(storage.getString('onboarding_setup_step'), isNull);
  });

  testWidgets('failure cancels a pending advance and manual retry resumes the requested key form', (tester) async {
    await render(tester, resume: 'access');
    prefs.saved.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AccessStepPage), findsOneWidget);
    await tap(tester, skip);
    expect(find.byType(ConnectPage), findsOneWidget);
    await chooseWhileInstalling(tester, appL10n.shellUseApiKey);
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
    expect(find.byType(ApiKeyPage), findsOneWidget);
    expect(account.logins, 0);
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
    expect(find.byType(RuntimeSetupPage), findsNothing);
    expect(find.byType(ConnectPage), findsOneWidget);
    await chooseWhileInstalling(tester, appL10n.shellSignInDeepSeek);
    await tap(tester, back);
    expect(find.text(appL10n.shellSignInDeepSeek), findsOneWidget);
    await finish(tester);
    expect(account.logins, 0);
    expect(find.byType(ConnectPage), findsOneWidget);
    await tap(tester, back);
    expect(find.byKey(const ValueKey('access-summary-card')), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('onboarding_setup_step'), 'access');
    await tap(tester, back);
    expect(find.byKey(const ValueKey('access-step-calendar')), findsOneWidget);
    expect(runtime.installs, 1);
  });

  testWidgets('an active native install is never restarted; explicit sign-in resumes once', (tester) async {
    await render(
      tester,
      resume: 'connect',
      initial: const RuntimeStatus(phase: RuntimePhase.installing),
    );
    prefs.saved.complete();
    await tester.pumpAndSettle();
    expect(runtime.installs, 0);
    expect(account.logins, 0);
    await chooseWhileInstalling(tester, appL10n.shellSignInDeepSeek);
    await finish(tester);
    expect(account.logins, 1);
    expect(runtime.starts, 1);
    expect(runtime.installs, 0);
  });

  testWidgets('a failed bridge does not block setup or auto-retry; later cannot enter home without DSH', (
    tester,
  ) async {
    await render(tester, resume: 'appearance', rejectInstall: true);
    prefs.saved.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AppearanceStepPage), findsOneWidget);
    await tap(tester, find.text(appL10n.commonContinue));
    await tap(tester, find.text(appL10n.commonContinue));
    await tap(tester, skip);
    await chooseWhileInstalling(tester, appL10n.shellSetUpLater);
    expect(runtime.installs, 1);
    expect(find.text('Home'), findsNothing);
    expect(find.text(appL10n.commonRetry), findsOneWidget);
    runtime.rejectInstall = false;
    await tester.tap(find.text(appL10n.commonRetry));
    await tester.pump();
    await finish(tester);
    expect(runtime.installs, 2);
    expect(find.text('Home'), findsOneWidget);
    expect(account.logins, 0);
    expect((await SharedPreferences.getInstance()).getBool('onboarding_key_skipped'), isTrue);
  });

  testWidgets('already configured users wait after permissions and can go back without restarting', (tester) async {
    await render(tester, resume: 'access', configured: true);
    prefs.saved.complete();
    await tester.pumpAndSettle();
    await tester.tap(skip);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(RuntimeSetupPage), findsOneWidget);
    expect(tester.widget<OnboardingStepBar>(find.byType(OnboardingStepBar)).step, 5);
    await tap(tester, back);
    expect(find.byType(AccessStepPage), findsOneWidget);
    await finish(tester);
    await tap(tester, skip);
    expect(find.text('Home'), findsOneWidget);
    expect(runtime.installs, 1);
    expect(account.logins, 0);
  });

  testWidgets('a checkpoint never overrides disabled auto-recovery after repeated crashes', (tester) async {
    await render(
      tester,
      resume: 'connect',
      initial: const RuntimeStatus(
        phase: RuntimePhase.installed,
        installedVersion: '1',
        bundledVersion: '1',
        strikes: 2,
        autoSafe: false,
      ),
    );
    prefs.saved.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ConnectPage), findsOneWidget);
    expect(runtime.installs, 0);
    expect(runtime.starts, 0);
    expect(account.logins, 0);
  });
}
