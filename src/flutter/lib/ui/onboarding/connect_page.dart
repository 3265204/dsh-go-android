import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../feel/feel.dart';
import '../../l10n/l10n.dart';
import '../../state/account/account_state.dart';
import '../../state/core/onboarding_state.dart';
import '../account/account_widgets.dart';
import '../common/step_transition.dart';
import '../providers/provider_form_page.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import './api_key_page.dart';
import './onboarding_button.dart';
import './onboarding_scaffold.dart';
import './runtime_setup_page.dart';
import './setup_progress.dart';

/// First-run "connect DeepSeek" step: DeepSeek account sign-in first (no API
/// key needed), the API key as the alternative, another provider (own Base URL
/// and key), or skip for now.
///
/// On first run the gate starts the engine alongside setup. The choices can
/// appear immediately; the browser callback and key storage need the runtime.
class ConnectPage extends ConsumerStatefulWidget {
  const ConnectPage({super.key, required this.onDone, this.onBack, this.firstRun = false});

  /// Called after a successful sign-in, a saved key, a saved custom provider,
  /// or "稍后设置".
  final VoidCallback onDone;
  final VoidCallback? onBack;
  final bool firstRun;

  @override
  ConsumerState<ConnectPage> createState() => _ConnectPageState();
}

class _ConnectPageState extends ConsumerState<ConnectPage> {
  late final AppLifecycleListener _lifecycle;
  bool _keyEntry = false;
  bool _succeeded = false;
  bool _leaving = false;

  // Kept only for this visit: Back or a relaunch cancels the pending action,
  // never the native installation. A saved checkpoint cannot authorize login.
  VoidCallback? _afterSetup;
  Timer? _doneTimer;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => ref.read(accountProvider.notifier).noteAppResumed());
    if (widget.firstRun) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(accountEngineStarterProvider)().catchError((_) {}));
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _doneTimer?.cancel();
    super.dispose();
  }

  void _whenReady(VoidCallback action) {
    if (_afterSetup != null || _succeeded || _leaving) return;
    if (widget.firstRun && ref.read(setupRuntimeProvider) != SetupRuntime.ready) {
      setState(() => _afterSetup = action);
    } else {
      action();
    }
  }

  void _resumeAction() {
    final action = _afterSetup;
    if (action == null) return;
    setState(() => _afterSetup = null);
    action();
  }

  Future<void> _signIn() async {
    if (ref.read(accountProvider).signedIn) return _onSignedIn();
    await ref.read(accountProvider.notifier).signIn(brightness: Theme.of(context).brightness);
  }

  void _enterKey() {
    ref.read(accountProvider.notifier).dismissFailure();
    setState(() => _keyEntry = true);
  }

  Future<void> _onSignedIn() async {
    if (_succeeded || _leaving || _keyEntry || _afterSetup != null) return;
    setState(() => _succeeded = true);
    // The ring fills and turns into the check: signed in.
    Feel.finished();
    // Signed in counts as "connected": don't bring this step back on the next launch.
    await ref.read(onboardingPrefsProvider.notifier).setKeySkipped(true);
    if (!mounted) return;
    _doneTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) widget.onDone();
    });
  }

  Future<void> _skip() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    await ref.read(onboardingPrefsProvider.notifier).setKeySkipped(true);
    if (mounted) widget.onDone();
  }

  /// The add-provider form over this step; the engine is already starting.
  Future<void> _otherProvider() async {
    ref.read(accountProvider.notifier).dismissFailure();
    final route = MaterialPageRoute<String>(builder: (_) => const ProviderFormPage());
    final id = await Navigator.of(context).push(route);
    if (id == null || !mounted) return;
    // push() resolves when pop begins, before the form leaves the screen.
    await route.completed;
    if (mounted) await _skip();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(accountProvider.select((s) => s.signedIn), (prev, signedIn) {
      if (signedIn && prev == false) unawaited(_onSignedIn());
    });
    final state = ref.watch(accountProvider);
    final Widget page;
    if (_afterSetup != null) {
      page = RuntimeSetupPage(key: const ValueKey('waiting-for-runtime'), onDone: _resumeAction);
    } else if (_keyEntry) {
      page = ApiKeyPage(
        key: const ValueKey('key'),
        onDone: widget.onDone,
        onBack: () => setState(() => _keyEntry = false),
      );
    } else if (_succeeded || state.signingIn) {
      page = _SigningIn(key: const ValueKey('signing'), state: state, succeeded: _succeeded);
    } else {
      page = _Choose(
        key: const ValueKey('choose'),
        state: state,
        onSignIn: () => _whenReady(_signIn),
        onApiKey: () => _whenReady(_enterKey),
        onOther: () => _whenReady(_otherProvider),
        onSkip: () => _whenReady(_skip),
      );
    }
    return AppStepTransition(
      step: page is _Choose
          ? 0
          : page is RuntimeSetupPage
          ? 1
          : 2,
      child: page is ApiKeyPage
          ? page
          : PopScope<void>(
              key: page.key,
              canPop: page is _Choose && widget.onBack == null && !_leaving,
              onPopInvokedWithResult: (didPop, result) {
                if (didPop || _succeeded || _leaving) return;
                if (_afterSetup != null) {
                  setState(() => _afterSetup = null);
                } else if (state.signingIn) {
                  unawaited(ref.read(accountProvider.notifier).cancel());
                } else {
                  widget.onBack?.call();
                }
              },
              child: AbsorbPointer(absorbing: _leaving, child: page),
            ),
    );
  }
}

class _Choose extends StatelessWidget {
  const _Choose({
    super.key,
    required this.state,
    required this.onSignIn,
    required this.onApiKey,
    required this.onOther,
    required this.onSkip,
  });

  final AccountState state;
  final VoidCallback onSignIn;
  final VoidCallback onApiKey;
  final VoidCallback onOther;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = DshColors.of(context);
    final unsupported = state.phase == AccountPhase.unsupported;
    return OnboardingScaffold(
      actions: OnboardingActions(
        primary: unsupported
            ? onboardingButton(onPressed: onApiKey, label: l10n.shellUseApiKey)
            : onboardingButton(onPressed: onSignIn, label: l10n.shellSignInDeepSeek),
        secondary: Row(
          children: [
            for (final (label, onTap) in [(l10n.shellOtherProviders, onOther), (l10n.shellSetUpLater, onSkip)])
              Expanded(
                child: TextButton(
                  onPressed: onTap,
                  style: TextButton.styleFrom(foregroundColor: scheme.onSurfaceVariant),
                  child: Text(label, textAlign: TextAlign.center),
                ),
              ),
          ],
        ),
      ),
      children: [
        const Spacer(),
        OnboardingHeader(
          icon: AppIcons.account,
          title: l10n.shellConnectDeepSeek,
          message: l10n.shellConnectDeepSeekMessage,
        ),
        const SizedBox(height: 28),
        const AccountFacts(),
        if (state.failure case final failure?) ...[const SizedBox(height: 16), SignInFailureCard(failure: failure)],
        const Spacer(flex: 2),
        const SizedBox(height: 24),
        if (unsupported)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              l10n.shellAccountSignInUnsupported,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: colors.warning),
            ),
          )
        else
          onboardingButton(outlined: true, onPressed: onApiKey, label: l10n.shellUseApiKey),
      ],
    );
  }
}

class _SigningIn extends StatelessWidget {
  const _SigningIn({super.key, required this.state, required this.succeeded});

  final AccountState state;
  final bool succeeded;

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      children: [
        const Spacer(flex: 3),
        SignInStatus(state: state, succeeded: succeeded, haloSize: 148),
        const Spacer(flex: 3),
        const SizedBox(height: 24),
        // Keep the slot when done so the halo does not jump.
        Opacity(
          opacity: succeeded ? 0 : 1,
          child: IgnorePointer(
            ignoring: succeeded,
            child: SignInActions(state: state),
          ),
        ),
      ],
    );
  }
}
